import 'package:app_admin/services/app_service.dart';
import 'package:app_admin/services/firebase_service.dart';
import 'package:app_admin/utils/custom_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/svg.dart';
import 'package:rounded_loading_button_plus/rounded_loading_button.dart';
import '../components/responsive.dart';
import '../configs/config.dart';
import '../providers/license_provider.dart';
import '../services/api_service.dart';
import '../utils/next_screen.dart';
import 'home.dart';

class VerifyInfo extends ConsumerStatefulWidget {
  const VerifyInfo({Key? key}) : super(key: key);

  @override
  ConsumerState<VerifyInfo> createState() => _VerifyInfoState();
}

class _VerifyInfoState extends ConsumerState<VerifyInfo> {
  var codeCtrl = TextEditingController();
  var formKey = GlobalKey<FormState>();

  final _btnCtlr = RoundedLoadingButtonController();

  _checkVerification() async {
    _btnCtlr.start();
    final LicenseType licenseType = await APIService().verifyPurchaseCode(codeCtrl.text.trim());
    final bool isVerified = licenseType != LicenseType.none;
    if (isVerified) {
      await FirebaseService().updateLicense(_getLicenseString(licenseType));
      ref.invalidate(licenseProvider);
      _btnCtlr.success();
      await Future.delayed(const Duration(milliseconds: 500)).then((value) {
        if (!mounted) return;
        NextScreen().nextScreenReplaceAnimation(context, const HomePage());
      });
    } else {
      _btnCtlr.reset();
      if (!mounted) return;
      openCustomDialog(context, 'Invalid Purchase Code!', '');
    }
  }

  static String? _getLicenseString(LicenseType license) {
    if (license == LicenseType.regular) {
      return 'regular';
    } else if (license == LicenseType.extended) {
      return 'extended';
    } else {
      return null;
    }
  }

  void _handleVerification() async {
    if (formKey.currentState!.validate()) {
      formKey.currentState!.save();
      _checkVerification();
    }
  }

  @override
  void dispose() {
    codeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        color: Colors.indigo.withValues(alpha: 0.1),
        child: Row(
          children: [
            Visibility(
              visible: Responsive.isDesktop(context) || Responsive.isDesktopLarge(context),
              child: Flexible(
                flex: 1,
                fit: FlexFit.tight,
                child: SvgPicture.asset(
                  Config.verifyImageString,
                  alignment: Alignment.center,
                  height: 400,
                  width: 400,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            Flexible(
              flex: 1,
              fit: FlexFit.tight,
              child: Form(
                key: formKey,
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: MediaQuery.of(context).size.width * 0.09),
                  color: Colors.white,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.verified_user_rounded,
                        size: 80,
                        color: Theme.of(context).primaryColor,
                      ),
                      const SizedBox(
                        height: 20,
                      ),
                      Text(
                        'Verify Your Purchase',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(
                        height: 5,
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('Where is Your Purchase Code?', style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.blueGrey)),
                          const SizedBox(
                            width: 10,
                          ),
                          InkWell(
                            onTap: () => AppService()
                                .openLink(context, 'https://help.market.envato.com/hc/en-us/articles/202822600-Where-Is-My-Purchase-Code-'),
                            child: const Text(
                              'Check',
                              style: TextStyle(color: Colors.blue, fontSize: 15, fontWeight: FontWeight.w500, decoration: TextDecoration.underline),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(
                        height: 80,
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Purchase Code',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(
                            height: 10,
                          ),
                          Container(
                            color: Colors.grey.shade100,
                            child: TextFormField(
                              controller: codeCtrl,
                              validator: (value) {
                                if (value!.isEmpty) return 'Purchase code is required';
                                return null;
                              },
                              decoration: InputDecoration(
                                suffixIcon: IconButton(
                                  onPressed: () => codeCtrl.clear(),
                                  icon: const Icon(Icons.clear),
                                ),
                                hintText: 'Your Purchase Code',
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.all(15),
                              ),
                            ),
                          ),
                          const SizedBox(
                            height: 80,
                          ),
                          RoundedLoadingButton(
                            onPressed: _handleVerification,
                            controller: _btnCtlr,
                            color: Theme.of(context).primaryColor,
                            width: MediaQuery.of(context).size.width,
                            borderRadius: 0,
                            height: 55,
                            animateOnTap: false,
                            elevation: 0,
                            child: Text(
                              'Verify',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
