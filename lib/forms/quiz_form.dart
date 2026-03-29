import 'package:app_admin/components/category_dropdown.dart';
import 'package:app_admin/components/html_editor.dart';
import 'package:app_admin/configs/config.dart';
import 'package:app_admin/configs/constants.dart';
import 'package:app_admin/models/live_quiz_data.dart';
import 'package:app_admin/models/quiz.dart';
import 'package:app_admin/providers/dashboard_providers.dart';
import 'package:app_admin/providers/user_role_provider.dart';
import 'package:app_admin/services/app_service.dart';
import 'package:app_admin/utils/custom_dialog.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:html_editor_enhanced/html_editor.dart';
import 'package:image_picker/image_picker.dart';
import 'package:rounded_loading_button_plus/rounded_loading_button.dart';
import '../components/image_textfield.dart';
import '../services/firebase_service.dart';

class QuizForm extends ConsumerStatefulWidget {
  const QuizForm({Key? key, required this.quiz, this.onQuizUpdated}) : super(key: key);

  final Quiz? quiz;
  final VoidCallback? onQuizUpdated;

  @override
  ConsumerState<QuizForm> createState() => _QuizFormState();
}

class _QuizFormState extends ConsumerState<QuizForm> {
  late String _submitBtnText;
  late String _dialogText;
  var nameCtlr = TextEditingController();
  var thumbnailUrlCtlr = TextEditingController();
  var timeCtlr = TextEditingController();
  var pointsReqCtlr = TextEditingController();
  final _btnCtlr = RoundedLoadingButtonController();
  var formKey = GlobalKey<FormState>();
  final FirebaseFirestore firestore = FirebaseFirestore.instance;
  final String collectionName = 'quizes';

  final HtmlEditorController controller = HtmlEditorController();
  String? _selectedCategoryId;
  bool _timer = true;
  final int _defaultQuizTime = 2; //2 minutes as default
  XFile? _selectedImage;
  String? _qOrderString;
  bool _isLive = false;
  DateTime? _startAt;
  DateTime? _endAt;
  bool _canPlayAgain = true;
  bool _canSkipQuestion = true;
  bool _showInstantAnswer = false;

  _onPickImage() async {
    XFile? image = await AppService().pickImage();
    if (image != null) {
      setState(() {
        _selectedImage = image;
        thumbnailUrlCtlr.text = image.name;
      });
    }
  }

  initData() {
    if (widget.quiz == null) {
      timeCtlr.text = _defaultQuizTime.toString();
    } else {
      _selectedCategoryId = widget.quiz!.parentId;
      _timer = widget.quiz!.timer!;
      timeCtlr.text = widget.quiz!.quizTime.toString();
      nameCtlr.text = widget.quiz!.name!;
      thumbnailUrlCtlr.text = widget.quiz!.thumbnailUrl!;
      timeCtlr.text = widget.quiz!.quizTime.toString();
      pointsReqCtlr.text = widget.quiz!.pointsRequired.toString();
      _qOrderString = AppService.setQuestionOrderString(widget.quiz!.questionOrder);
      if (widget.quiz!.liveQuiz != null) {
        _isLive = widget.quiz!.liveQuiz!.isLive;
        _startAt = widget.quiz!.liveQuiz!.startAtDateTime;
        _endAt = widget.quiz!.liveQuiz!.endAtDateTime;
      }
      _canPlayAgain = widget.quiz!.canPlayAgain ?? true;
      _canSkipQuestion = widget.quiz!.canSkipQuestion ?? true;
      _showInstantAnswer = widget.quiz!.showInstantAnswer ?? false;
    }
  }

  @override
  void initState() {
    _submitBtnText = widget.quiz == null ? 'Upload Quiz' : 'Update Quiz';
    _dialogText = widget.quiz == null ? 'Uploaded Successfully!' : 'Updated Successfully!';
    initData();
    super.initState();
  }

  void _handleSubmit() async {
    if (hasAccess(ref)) {
      if (_selectedCategoryId != null) {
        if (formKey.currentState!.validate()) {
          formKey.currentState!.save();
          // Validate live quiz fields
          if (_isLive) {
            if (_startAt == null || _endAt == null) {
              openCustomDialog(context, 'Please select both start and end times for live quiz', '');
              return;
            }
            if (_endAt!.isBefore(_startAt!) || _endAt!.isAtSameMomentAs(_startAt!)) {
              openCustomDialog(context, 'End time must be after start time', '');
              return;
            }
          }
          if (await controller.getText() != '') {
            if (_selectedImage != null) {
              //local image
              _btnCtlr.start();
              await FirebaseService().uploadImageToFirebaseHosting(_selectedImage!, 'quiz_thumbnails').then((String? imageUrl) {
                if (imageUrl != null) {
                  setState(() => thumbnailUrlCtlr.text = imageUrl);
                  _uploadProcedure();
                } else {
                  setState(() {
                    _selectedImage = null;
                    thumbnailUrlCtlr.clear();
                    _btnCtlr.reset();
                  });
                }
              });
            } else {
              //netwok image
              _btnCtlr.start();
              _uploadProcedure();
            }
          } else {
            // ignore: use_build_context_synchronously
            openCustomDialog(context, "Description can't be empty", '');
          }
        }
      } else {
        openCustomDialog(context, 'Select A Category First', '');
      }
    } else {
      openCustomDialog(context, Config.testingDialog, '');
    }
  }

  _uploadProcedure() async {
    await uploadQuiz().then((value) async {
      if (widget.quiz == null) {
        await FirebaseService().increaseQuizCountInCategory(_selectedCategoryId!);
        ref.invalidate(quizzesCountProvider);
      }
      _btnCtlr.success();
      debugPrint('Upload Complete');
      if (!mounted) return;
      Navigator.pop(context);
      openCustomDialog(context, _dialogText, '');
      // Trigger refresh callback if provided
      widget.onQuizUpdated?.call();
    });
  }

  Future uploadQuiz() async {
    String docId = widget.quiz == null ? firestore.collection(collectionName).doc().id : widget.quiz!.id!;
    final String qOrder = AppService.getQuestionOrder(_qOrderString);
    final String description = await controller.getText();
    final int questionCount = widget.quiz == null ? 0 : widget.quiz!.questionCount!;
    
    LiveQuizData? liveQuizData;
    if (_isLive) {
      liveQuizData = LiveQuizData(
        isLive: true,
        startAt: _startAt,
        endAt: _endAt,
      );
    }
    
    Quiz d = Quiz(
        id: docId,
        name: nameCtlr.text,
        thumbnailUrl: thumbnailUrlCtlr.text,
        timer: _timer,
        parentId: _selectedCategoryId,
        quizTime: _timer ? int.parse(timeCtlr.text) : 0,
        questionCount: questionCount,
        pointsRequired: int.parse(pointsReqCtlr.text),
        description: description,
        questionOrder: qOrder,
        liveQuiz: liveQuizData,
        canPlayAgain: _canPlayAgain,
        canSkipQuestion: _canSkipQuestion,
        showInstantAnswer: _showInstantAnswer);
    Map<String, dynamic> data = Quiz.getMap(d);
    await firestore.collection(collectionName).doc(docId).set(data, SetOptions(merge: true));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.only(left: 20, top: 20),
          child: InkWell(
            child: const CircleAvatar(
              radius: 20,
              child: Icon(Icons.close),
            ),
            onTap: () => Navigator.pop(context),
          ),
        ),
      ),
      backgroundColor: Colors.white,
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.only(bottom: 15, top: 15),
        child: RoundedLoadingButton(
          animateOnTap: false,
          borderRadius: 5,
          width: 300,
          controller: _btnCtlr,
          onPressed: () => _handleSubmit(),
          color: Theme.of(context).primaryColor,
          elevation: 0,
          child: Wrap(
            children: [
              Text(
                _submitBtnText,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white),
              )
            ],
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(30),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(bottom: 5),
                          child: Text(
                            'Category',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ),
                        CategoryDropdown(
                          selectedCategoryId: _selectedCategoryId,
                          onChanged: (value) {
                            _selectedCategoryId = value;
                            setState(() {});
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(
                    width: 15,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(bottom: 5),
                          child: Text(
                            'Quiz Name',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ),
                        TextFormField(
                            controller: nameCtlr,
                            decoration: InputDecoration(
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                hintText: 'Enter Quiz Title',
                                suffixIcon: IconButton(
                                  icon: const Icon(Icons.close),
                                  onPressed: () => nameCtlr.clear(),
                                )),
                            validator: (value) {
                              if (value!.isEmpty) return 'Value is empty';
                              return null;
                            }),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(
                height: 30,
              ),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(bottom: 5),
                          child: Text(
                            'Quiz Thumbnail Image',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ),
                        ImageTextField(
                          imageCtrl: thumbnailUrlCtlr,
                          imageFile: _selectedImage,
                          onClear: () {
                            setState(() {
                              _selectedImage = null;
                            });
                          },
                          onPickImage: _onPickImage,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(
                    width: 15,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(bottom: 5),
                          child: Text(
                            'Points Required To Play This Quiz',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ),
                        SizedBox(
                          width: 200,
                          child: TextFormField(
                              controller: pointsReqCtlr,
                              keyboardType: TextInputType.number,
                              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
                              decoration: InputDecoration(
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                  hintText: 'Enter Points',
                                  suffixIcon: IconButton(
                                    icon: const Icon(Icons.close),
                                    onPressed: () => nameCtlr.clear(),
                                  )),
                              validator: (value) {
                                if (value!.isEmpty) return 'Value is empty';
                                return null;
                              }),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(
                height: 30,
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Text(
                  'Question Order',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              _questionOrderDropdown(),
              const SizedBox(
                height: 30,
              ),
              _timerWidget(context),
              const SizedBox(
                height: 30,
              ),
              _replayQuizWidget(context),
              const SizedBox(
                height: 30,
              ),
              _canSkipQuestionWidget(context),
              const SizedBox(
                height: 30,
              ),
              _showInstantAnswerWidget(context),
              const SizedBox(
                height: 30,
              ),
              _liveQuizToggle(context),
              if (_isLive) ...[
                const SizedBox(height: 30),
                _liveQuizFields(context),
              ],
              const SizedBox(
                height: 30,
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Text(
                  'Enter Quiz Description',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              Container(
                  decoration: BoxDecoration(color: Colors.grey[100], border: Border.all(width: 2, color: Colors.grey[300]!)),
                  child: CustomHtmlEditor(
                    controller: controller,
                    initialText: widget.quiz == null ? '' : widget.quiz!.description.toString(),
                  )),
              const SizedBox(
                height: 50,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Row _timerWidget(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        Icon(
          CupertinoIcons.timer,
          size: 20,
          color: Theme.of(context).primaryColor,
        ),
        const SizedBox(
          width: 5,
        ),
        const Text('Timer: '),
        const SizedBox(
          width: 30,
        ),
        RadioGroup<bool>(
          groupValue: _timer,
          onChanged: (bool? value) {
            if (value == null) return;
            setState(() {
              _timer = value;
            });
          },
          child: Row(
            children: [
              Radio<bool>(
                value: true,
                activeColor: Theme.of(context).primaryColor,
              ),
              const Text('On'),
              const SizedBox(
                width: 10,
              ),
              Radio<bool>(
                value: false,
                activeColor: Theme.of(context).primaryColor,
              ),
              const Text('Off'),
            ],
          ),
        ),
        const SizedBox(
          width: 20,
        ),
        Expanded(
          child: Visibility(
            visible: _timer,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Text(
                    'Timer In Minutes Per Complete Quiz',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                SizedBox(
                  width: 180,
                  child: TextFormField(
                      controller: timeCtlr,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(2)],
                      decoration: InputDecoration(
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          hintText: 'Timer in Minutes',
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () => timeCtlr.clear(),
                          )),
                      validator: (value) {
                        if (value!.isEmpty) return 'Value is empty';
                        return null;
                      }),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _questionOrderDropdown() {
    return Container(
        height: 50,
        padding: const EdgeInsets.only(left: 15, right: 15),
        decoration: BoxDecoration(color: Colors.grey[200], border: Border.all(color: Colors.grey[300]!), borderRadius: BorderRadius.circular(30)),
        child: DropdownButtonFormField(
            itemHeight: 50,
            decoration: const InputDecoration(border: InputBorder.none),
            onChanged: (dynamic value) {
              setState(() {
                _qOrderString = value;
              });
            },
            initialValue: _qOrderString,
            hint: const Text('Select Question Order'),
            items: Constants.questionOrders.map((f) {
              return DropdownMenuItem(
                value: f,
                child: Text(f),
              );
            }).toList()));
  }

  Widget _liveQuizToggle(BuildContext context) {
    return Row(
      children: [
        Icon(
          CupertinoIcons.clock,
          size: 20,
          color: Theme.of(context).primaryColor,
        ),
        const SizedBox(width: 5),
        const Text('Live Quiz: '),
        const SizedBox(width: 30),
        RadioGroup<bool>(
          groupValue: _isLive,
          onChanged: (bool? value) {
            if (value == null) return;
            setState(() {
              _isLive = value;
              if (!_isLive) {
                _startAt = null;
                _endAt = null;
              }
            });
          },
          child: Row(
            children: [
              Radio<bool>(
                value: true,
                activeColor: Theme.of(context).primaryColor,
              ),
              const Text('Yes'),
              const SizedBox(width: 10),
              Radio<bool>(
                value: false,
                activeColor: Theme.of(context).primaryColor,
              ),
              const Text('No'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _liveQuizFields(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Text(
                      'Start Time',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                  InkWell(
                    onTap: () async {
                      if (!mounted) return;
                      final currentContext = context;
                      final DateTime? picked = await showDatePicker(
                        context: currentContext,
                        initialDate: _startAt ?? DateTime.now(),
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (picked != null && mounted) {
                        final TimeOfDay? time = await showTimePicker(
                          // ignore: use_build_context_synchronously
                          context: currentContext,
                          initialTime: _startAt != null 
                              ? TimeOfDay.fromDateTime(_startAt!)
                              : TimeOfDay.now(),
                        );
                        if (time != null && mounted) {
                          setState(() {
                            _startAt = DateTime(
                              picked.year,
                              picked.month,
                              picked.day,
                              time.hour,
                              time.minute,
                            );
                          });
                        }
                      }
                    },
                    child: Container(
                      height: 50,
                      padding: const EdgeInsets.symmetric(horizontal: 15),
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        border: Border.all(color: Colors.grey[300]!),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _startAt != null
                                ? AppService.getDateTime(_startAt)
                                : 'Select Start Time',
                            style: TextStyle(
                              color: _startAt != null ? Colors.black : Colors.grey[600],
                            ),
                          ),
                          const Icon(Icons.calendar_today, size: 20),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Text(
                      'End Time',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                  InkWell(
                    onTap: () async {
                      if (!mounted) return;
                      final currentContext = context;
                      final DateTime? picked = await showDatePicker(
                        context: currentContext,
                        initialDate: _endAt ?? (_startAt ?? DateTime.now()),
                        firstDate: _startAt ?? DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (picked != null && mounted) {
                        final TimeOfDay? time = await showTimePicker(
                          // ignore: use_build_context_synchronously
                          context: currentContext,
                          initialTime: _endAt != null 
                              ? TimeOfDay.fromDateTime(_endAt!)
                              : TimeOfDay.now(),
                        );
                        if (time != null && mounted) {
                          setState(() {
                            _endAt = DateTime(
                              picked.year,
                              picked.month,
                              picked.day,
                              time.hour,
                              time.minute,
                            );
                          });
                        }
                      }
                    },
                    child: Container(
                      height: 50,
                      padding: const EdgeInsets.symmetric(horizontal: 15),
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        border: Border.all(color: Colors.grey[300]!),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _endAt != null
                                ? AppService.getDateTime(_endAt)
                                : 'Select End Time',
                            style: TextStyle(
                              color: _endAt != null ? Colors.black : Colors.grey[600],
                            ),
                          ),
                          const Icon(Icons.calendar_today, size: 20),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Row _replayQuizWidget(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        Icon(
          CupertinoIcons.repeat,
          size: 20,
          color: Theme.of(context).primaryColor,
        ),
        const SizedBox(
          width: 5,
        ),
        const Text('Replay Quiz: '),
        const SizedBox(
          width: 30,
        ),
        RadioGroup<bool>(
          groupValue: _canPlayAgain,
          onChanged: (bool? value) {
            if (value == null) return;
            setState(() {
              _canPlayAgain = value;
            });
          },
          child: Row(
            children: [
              Radio<bool>(
                value: true,
                activeColor: Theme.of(context).primaryColor,
              ),
              const Text('Yes'),
              const SizedBox(
                width: 10,
              ),
              Radio<bool>(
                value: false,
                activeColor: Theme.of(context).primaryColor,
              ),
              const Text('No'),
            ],
          ),
        ),
      ],
    );
  }

  Row _canSkipQuestionWidget(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        Icon(
          CupertinoIcons.arrow_right_circle,
          size: 20,
          color: Theme.of(context).primaryColor,
        ),
        const SizedBox(
          width: 5,
        ),
        const Text('Can Skip Question: '),
        const SizedBox(
          width: 30,
        ),
        RadioGroup<bool>(
          groupValue: _canSkipQuestion,
          onChanged: (bool? value) {
            if (value == null) return;
            setState(() {
              _canSkipQuestion = value;
            });
          },
          child: Row(
            children: [
              Radio<bool>(
                value: true,
                activeColor: Theme.of(context).primaryColor,
              ),
              const Text('Yes'),
              const SizedBox(
                width: 10,
              ),
              Radio<bool>(
                value: false,
                activeColor: Theme.of(context).primaryColor,
              ),
              const Text('No'),
            ],
          ),
        ),
      ],
    );
  }

  Row _showInstantAnswerWidget(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        Icon(
          CupertinoIcons.eye,
          size: 20,
          color: Theme.of(context).primaryColor,
        ),
        const SizedBox(
          width: 5,
        ),
        const Text('Show Instant Answer: '),
        const SizedBox(
          width: 30,
        ),
        RadioGroup<bool>(
          groupValue: _showInstantAnswer,
          onChanged: (bool? value) {
            if (value == null) return;
            setState(() {
              _showInstantAnswer = value;
            });
          },
          child: Row(
            children: [
              Radio<bool>(
                value: true,
                activeColor: Theme.of(context).primaryColor,
              ),
              const Text('Yes'),
              const SizedBox(
                width: 10,
              ),
              Radio<bool>(
                value: false,
                activeColor: Theme.of(context).primaryColor,
              ),
              const Text('No'),
            ],
          ),
        ),
      ],
    );
  }
}
