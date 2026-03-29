import 'package:app_admin/configs/config.dart';
import 'package:app_admin/utils/custom_dialog.dart';
import 'package:app_admin/utils/next_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/svg.dart';
import 'package:rounded_loading_button_plus/rounded_loading_button.dart';
import '../components/responsive.dart';
import '../models/user.dart';
import '../providers/license_provider.dart';
import '../providers/user_data_provider.dart';
import '../providers/user_role_provider.dart';
import '../services/auth_service.dart';
import 'home.dart';
import 'verify_info.dart';

class SignInPage extends ConsumerStatefulWidget {
  const SignInPage({Key? key}) : super(key: key);

  @override
  ConsumerState<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends ConsumerState<SignInPage> {
  var passwordCtrl = TextEditingController();
  var emailCtrl = TextEditingController();
  var formKey = GlobalKey<FormState>();
  String? password;
  final _btnCtlr = RoundedLoadingButtonController();
  bool _obsecureText = true;
  IconData _lockIcon = CupertinoIcons.eye_fill;

  _onChangeVisiblity() {
    if (_obsecureText == true) {
      setState(() {
        _obsecureText = false;
        _lockIcon = CupertinoIcons.eye;
      });
    } else {
      setState(() {
        _obsecureText = true;
        _lockIcon = CupertinoIcons.eye_fill;
      });
    }
  }

  void _handleSignIn() async {
    if (formKey.currentState!.validate()) {
      formKey.currentState!.save();
      _btnCtlr.start();
      await AuthService().loginWithEmailPassword(emailCtrl.text, passwordCtrl.text).then((UserCredential? user) async {
        if (user != null) {
          debugPrint('Login Success');

          await ref.read(userDataProvider.notifier).getData();
          final UserModel? userData = ref.read(userDataProvider);
          final UserRoles role = AuthService.getUserRole(userData);
          ref.read(userRoleProvider.notifier).update((state) => role);

          if (role == UserRoles.admin || role == UserRoles.editor) {
            final LicenseType license = await ref.read(licenseProvider.future);
            final bool isVerified = license != LicenseType.none;

            if (isVerified) {
              if (!mounted) return;
              NextScreen().nextScreenReplaceAnimation(context, const HomePage());
            } else {
              if (!mounted) return;
              NextScreen().nextScreenReplaceAnimation(context, const VerifyInfo());
            }
          } else {
            // Not ADMIN or AUTHOR
            await AuthService().adminLogout();
            _btnCtlr.reset();
            if (!mounted) return;
            openCustomDialog(context, 'The email is not authorized as an admin', '');
          }
        } else {
          _btnCtlr.reset();
          debugPrint('SignInErorr');
          if (!mounted) return;
          openCustomDialog(context, 'Sign In Error! Please try again.', 'Email/Password is invalid');
        }
      });
    }
  }

  

  @override
  void dispose() {
    emailCtrl.dispose();
    passwordCtrl.dispose();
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
                  Config.loginImageString,
                  alignment: Alignment.center,
                  height: 400,
                  width: 400,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            Flexible(
              flex: 1,
              // fit: FlexFit.tight,
              child: Form(
                key: formKey,
                child: Container(
                  height: double.infinity,
                  width: double.infinity,
                  alignment: Alignment.center,
                  color: Colors.white,
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                      horizontal: _getHorizontalPadding(),
                      vertical: 30.0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Image.asset(Config.logo, width: 200),
                        const SizedBox(height: 10),
                        Text(
                          'Sign In to the Admin Panel',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.blueGrey),
                        ),
                        const SizedBox(
                          height: 50,
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Email',
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(
                              height: 10,
                            ),
                            Container(
                              color: Colors.grey.shade100,
                              child: TextFormField(
                                keyboardType: TextInputType.emailAddress,
                                controller: emailCtrl,
                                validator: (value) {
                                  if (value!.isEmpty) return 'Email is required';
                                  return null;
                                },
                                decoration: InputDecoration(
                                  suffixIcon: IconButton(
                                    onPressed: () => emailCtrl.clear(),
                                    icon: const Icon(Icons.clear),
                                  ),
                                  hintText: 'Email Address',
                                  border: InputBorder.none,
                                  contentPadding: const EdgeInsets.all(15),
                                ),
                              ),
                            ),
                            const SizedBox(
                              height: 30,
                            ),
                            Text(
                              'Password',
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(
                              height: 10,
                            ),
                            Container(
                              color: Colors.grey.shade100,
                              child: TextFormField(
                                controller: passwordCtrl,
                                obscureText: _obsecureText,
                                onFieldSubmitted: (_) => _handleSignIn(),
                                validator: (value) {
                                  if (value!.isEmpty) return 'Password is required';
                                  return null;
                                },
                                decoration: InputDecoration(
                                    suffixIcon: Wrap(
                                      children: [
                                        IconButton(onPressed: _onChangeVisiblity, icon: Icon(_lockIcon)),
                                        IconButton(onPressed: () => passwordCtrl.clear(), icon: const Icon(Icons.clear)),
                                      ],
                                    ),
                                    hintText: 'Your Password',
                                    border: InputBorder.none,
                                    contentPadding: const EdgeInsets.all(15)),
                              ),
                            ),
                            const SizedBox(
                              height: 50,
                            ),
                            RoundedLoadingButton(
                              onPressed: _handleSignIn,
                              controller: _btnCtlr,
                              color: Theme.of(context).primaryColor,
                              width: MediaQuery.of(context).size.width,
                              borderRadius: 0,
                              height: 55,
                              animateOnTap: false,
                              elevation: 0,
                              child: Text(
                                'Login',
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.white),
                              ),
                            ),
                            const SizedBox(
                              height: 20,
                            ),
                            
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  double _getHorizontalPadding() {
    if (Responsive.isDesktopLarge(context)) {
      return 120;
    } else if (Responsive.isDesktop(context)) {
      return 80;
    } else if (Responsive.isTablet(context)) {
      return 100;
    } else {
      return 30;
    }
  }
}
