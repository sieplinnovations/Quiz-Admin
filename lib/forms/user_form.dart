import 'package:app_admin/providers/user_role_provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rounded_loading_button_plus/rounded_loading_button.dart';
import '../configs/config.dart';
import '../services/firebase_service.dart';
import '../utils/custom_dialog.dart';

class UserForm extends ConsumerStatefulWidget {
  const UserForm({Key? key, this.onUserCreated}) : super(key: key);

  final VoidCallback? onUserCreated;

  @override
  ConsumerState<UserForm> createState() => _UserFormState();
}

class _UserFormState extends ConsumerState<UserForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _pointsController = TextEditingController();
  final _btnController = RoundedLoadingButtonController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _pointsController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (_formKey.currentState!.validate()) {
      if (hasAdminAccess(ref)) {
        _btnController.start();
        try {
          final name = _nameController.text.trim();
          final email = _emailController.text.trim();
          final password = _passwordController.text;
          final points = int.tryParse(_pointsController.text) ?? 0;

          // Use a secondary Firebase app to create the user without affecting the admin's session
          // This prevents the admin from being logged out when creating a new user
          FirebaseApp? secondaryApp;
          try {
            // Initialize a secondary Firebase app instance
            secondaryApp = await Firebase.initializeApp(
              name: 'UserCreationApp_${DateTime.now().millisecondsSinceEpoch}',
              options: Firebase.app().options,
            );

            // Create user using the secondary app's auth instance
            // This won't affect the primary app's authentication state
            final UserCredential userCredential = await FirebaseAuth.instanceFor(app: secondaryApp).createUserWithEmailAndPassword(
              email: email,
              password: password,
            );

            final String userId = userCredential.user!.uid;

            // Create user document in Firestore
            await FirebaseService().createUser(
              userId: userId,
              name: name,
              email: email,
              points: points,
            );

            // Sign out from the secondary app (doesn't affect primary app)
            await FirebaseAuth.instanceFor(app: secondaryApp).signOut();
          } finally {
            // Clean up: delete the secondary app instance
            if (secondaryApp != null) {
              await secondaryApp.delete();
            }
          }

          _btnController.success();
          if (!mounted) return;
          Navigator.pop(context);
          openCustomDialog(context, 'User Created Successfully!', '');
          // Trigger refresh callback if provided
          widget.onUserCreated?.call();
        } catch (e) {
          _btnController.reset();
          if (!mounted) return;
          String errorMessage = 'Failed to create user';
          if (e is FirebaseAuthException) {
            if (e.code == 'email-already-in-use') {
              errorMessage = 'Email is already in use';
            } else if (e.code == 'weak-password') {
              errorMessage = 'Password is too weak';
            } else if (e.code == 'invalid-email') {
              errorMessage = 'Invalid email address';
            } else {
              errorMessage = e.message ?? 'Failed to create user';
            }
          }
          openCustomDialog(context, errorMessage, '');
        }
      } else {
        openCustomDialog(context, Config.testingDialog, '');
      }
    } else {
      _btnController.reset();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.close,
            color: Colors.black,
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(30),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Create User',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600, color: Colors.black),
                ),
                Container(
                  margin: const EdgeInsets.only(top: 5, bottom: 10),
                  height: 3,
                  width: 200,
                  decoration: BoxDecoration(color: Colors.indigoAccent, borderRadius: BorderRadius.circular(15)),
                ),
                const SizedBox(height: 30),
                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Text(
                    'Name',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    hintText: 'Enter user name',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.person),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter name';
                    }
                    if (value.trim().isEmpty) {
                      return 'Name cannot be empty';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 30),
                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Text(
                    'Email',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    hintText: 'Enter email address',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.email),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter email';
                    }
                    if (!value.contains('@')) {
                      return 'Please enter a valid email';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 30),
                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Text(
                    'Password',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                TextFormField(
                  controller: _passwordController,
                  decoration: const InputDecoration(
                    hintText: 'Enter password',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.lock),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter password';
                    }
                    if (value.length < 6) {
                      return 'Password must be at least 6 characters';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 30),
                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Text(
                    'Points',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                TextFormField(
                  controller: _pointsController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    hintText: 'Enter initial points',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.stars),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter points';
                    }
                    final points = int.tryParse(value);
                    if (points == null || points < 0) {
                      return 'Please enter a valid number';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 50),
                Center(
                  child: RoundedLoadingButton(
                    controller: _btnController,
                    onPressed: _handleSubmit,
                    color: Theme.of(context).primaryColor,
                    child: const Text(
                      'Create User',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
