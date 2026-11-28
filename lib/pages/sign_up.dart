import 'dart:io';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_template/pages/sign_in.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';

class SignUp extends StatefulWidget {
  const SignUp({super.key});

  @override
  State<SignUp> createState() => _SignUpState();
}

class _SignUpState extends State<SignUp> {
  bool isLoading = false;
  bool obscurePassword = true;
  bool obscureConfirm = true;

  final TextEditingController passwordController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController confirmPasswordController =
      TextEditingController();
  final TextEditingController nameController = TextEditingController();

  final DatabaseReference _db = FirebaseDatabase.instance.ref();
  final ImagePicker _picker = ImagePicker();

  XFile? _pickedImage;
  CroppedFile? _croppedImage;

  // =========================
  // SnackBar
  // =========================

  void displaySnackBar(String msg, Color color) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, textAlign: TextAlign.center),
        backgroundColor: color,
      ),
    );
  }

  // =========================
  // اختيار وقص الصورة
  // =========================

  Future<void> _pickImage() async {
    if (isLoading) return;

    try {
      final XFile? picked = await _picker.pickImage(
        source: ImageSource.gallery,
      );

      if (picked == null || !mounted) return;

      final CroppedFile? cropped = await ImageCropper().cropImage(
        sourcePath: picked.path,
        aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Crop image',
            toolbarColor: Colors.black,
            toolbarWidgetColor: Colors.white,
            activeControlsWidgetColor: const Color(0xFF988561),
            initAspectRatio: CropAspectRatioPreset.square,
            lockAspectRatio: true,
            hideBottomControls: false,
            showCropGrid: true,
          ),
          IOSUiSettings(title: 'Crop image', aspectRatioLockEnabled: true),
        ],
      );

      if (!mounted) return;

      if (cropped != null) {
        setState(() {
          _croppedImage = cropped;
          _pickedImage = XFile(cropped.path);
        });
      } else {
        displaySnackBar('Crop cancelled', Colors.grey);
      }
    } catch (e) {
      displaySnackBar('Failed to select image: $e', Colors.red);
    }
  }

  // =========================
  // ضغط الصورة
  // =========================

  Future<Uint8List?> _compressPicked() async {
    final String? imagePath = _croppedImage?.path ?? _pickedImage?.path;

    if (imagePath == null) return null;

    try {
      final Uint8List bytes = await File(imagePath).readAsBytes();

      final List<int> compressed = await FlutterImageCompress.compressWithList(
        bytes,
        quality: 50,
        minWidth: 500,
        minHeight: 500,
        format: CompressFormat.jpeg,
      );

      return Uint8List.fromList(compressed);
    } catch (e) {
      displaySnackBar('Failed to compress image: $e', Colors.red);
      return null;
    }
  }

  // =========================
  // رفع الصورة إلى Firebase Storage
  // =========================

  Future<String?> _uploadTempBeforeRegister(String uid, Uint8List bytes) async {
    try {
      final Reference ref = FirebaseStorage.instance
          .ref()
          .child('users')
          .child(uid)
          .child('avatar.jpg');

      await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));

      return await ref.getDownloadURL();
    } catch (e) {
      displaySnackBar('Failed to upload image: $e', Colors.red);
      return null;
    }
  }

  // =========================
  // التحقق من الحقول
  // =========================

  bool checkFieldsValidation() {
    final String email = emailController.text.trim();
    final String password = passwordController.text;
    final String confirmPassword = confirmPasswordController.text;
    final String fullName = nameController.text.trim();

    if (fullName.length < 3) {
      displaySnackBar('Name must contain at least 3 characters', Colors.red);
      return false;
    }

    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

    if (!emailRegex.hasMatch(email)) {
      displaySnackBar('Email not correct', Colors.red);
      return false;
    }

    if (password.length < 6) {
      displaySnackBar('Password must be at least 6 characters', Colors.red);
      return false;
    }

    if (password != confirmPassword) {
      displaySnackBar('Passwords not matched', Colors.red);
      return false;
    }

    return true;
  }

  // =========================
  // إنشاء الحساب
  // =========================

  Future<void> registerNewUser() async {
    if (isLoading || !checkFieldsValidation()) return;

    setState(() {
      isLoading = true;
    });

    final String email = emailController.text.trim();
    final String password = passwordController.text;
    final String fullName = nameController.text.trim();

    try {
      // إنشاء حساب Firebase Authentication
      final UserCredential userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(email: email, password: password);

      final User? user = userCredential.user;

      if (user == null) {
        throw Exception('User creation failed');
      }

      final String uid = user.uid;

      // رفع الصورة إن اختار المستخدم صورة
      String? photoUrl;

      if (_pickedImage != null) {
        final Uint8List? compressed = await _compressPicked();

        if (compressed != null) {
          photoUrl = await _uploadTempBeforeRegister(uid, compressed);
        }
      }

      // تحديث بيانات حساب Firebase Auth
      await user.updateDisplayName(fullName);

      if (photoUrl != null) {
        await user.updatePhotoURL(photoUrl);
      }

      // حفظ بيانات المستخدم في Realtime Database
      await _db.child('users').child(uid).set({
        'name': fullName,
        'email': email,
        'photoUrl': photoUrl ?? '',
        'createdAt': ServerValue.timestamp,
      });

      // إرسال رسالة التحقق من البريد
      try {
        await user.sendEmailVerification();

        displaySnackBar('Verification email sent', Colors.green);
      } on FirebaseAuthException catch (e) {
        displaySnackBar(
          'Verification email error: ${e.message ?? e.code}',
          Colors.red,
        );
      }

      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      // تسجيل الخروج حتى يستطيع المستخدم تسجيل الدخول
      // بعد التحقق من البريد
      await FirebaseAuth.instance.signOut();

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const SignIn()),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      displaySnackBar(e.message ?? e.code, Colors.red);

      setState(() {
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      displaySnackBar('Unexpected error: $e', Colors.red);

      setState(() {
        isLoading = false;
      });
    }
  }

  // =========================
  // زر التسجيل
  // =========================

  void signUp() {
    registerNewUser();
  }

  // =========================
  // Dispose
  // =========================

  @override
  void dispose() {
    passwordController.dispose();
    emailController.dispose();
    confirmPasswordController.dispose();
    nameController.dispose();

    super.dispose();
  }

  // =========================
  // Build
  // =========================

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !isLoading,
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset('assets/images/background.png', fit: BoxFit.cover),

            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 32,
                ),
                child: Directionality(
                  textDirection: TextDirection.rtl,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const SizedBox(height: 20),

                      SvgPicture.asset(
                        'assets/svg/app_logo.svg',
                        height: 40,
                        width: 40,
                      ),

                      const SizedBox(height: 8),

                      const Text(
                        'App name',
                        style: TextStyle(fontSize: 16, color: Colors.black54),
                      ),

                      const SizedBox(height: 12),

                      const Text(
                        'Sign up page',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 20),

                      // صورة المستخدم
                      GestureDetector(
                        onTap: _pickImage,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _pickedImage != null
                                ? ClipOval(
                                    child: Image.file(
                                      File(_pickedImage!.path),
                                      width: 95,
                                      height: 95,
                                      fit: BoxFit.cover,
                                    ),
                                  )
                                : SvgPicture.asset(
                                    'assets/svg/add_photo.svg',
                                    width: 100,
                                    height: 100,
                                  ),

                            const SizedBox(height: 10),

                            const Text(
                              'Add your image',
                              style: TextStyle(
                                fontSize: 15,
                                color: Colors.black87,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),

                      // الاسم الكامل
                      TextField(
                        textAlign: TextAlign.right,
                        controller: nameController,
                        textCapitalization: TextCapitalization.words,
                        decoration: InputDecoration(
                          hintText: 'Full name',
                          prefixIcon: Padding(
                            padding: const EdgeInsets.all(14),
                            child: SvgPicture.asset(
                              'assets/svg/name_icon.svg',
                              width: 12,
                              height: 12,
                              colorFilter: const ColorFilter.mode(
                                Colors.black,
                                BlendMode.srcIn,
                              ),
                            ),
                          ),
                          filled: true,
                          fillColor: Colors.transparent,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(7),
                            borderSide: const BorderSide(color: Colors.black26),
                          ),
                        ),
                      ),

                      const SizedBox(height: 5),

                      // البريد الإلكتروني
                      TextField(
                        textAlign: TextAlign.right,
                        controller: emailController,
                        keyboardType: TextInputType.emailAddress,
                        autocorrect: false,
                        decoration: InputDecoration(
                          hintText: 'Email',
                          prefixIcon: Padding(
                            padding: const EdgeInsets.all(14),
                            child: SvgPicture.asset(
                              'assets/svg/email_icon.svg',
                              width: 13,
                              height: 13,
                              colorFilter: const ColorFilter.mode(
                                Colors.black,
                                BlendMode.srcIn,
                              ),
                            ),
                          ),
                          filled: true,
                          fillColor: Colors.transparent,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(7),
                            borderSide: const BorderSide(color: Colors.black26),
                          ),
                        ),
                      ),

                      const SizedBox(height: 5),

                      // كلمة المرور
                      TextField(
                        textAlign: TextAlign.right,
                        controller: passwordController,
                        obscureText: obscurePassword,
                        decoration: InputDecoration(
                          hintText: 'Password',
                          prefixIcon: Padding(
                            padding: const EdgeInsets.all(13),
                            child: SvgPicture.asset(
                              'assets/svg/password_icon.svg',
                              width: 22,
                              height: 22,
                              colorFilter: const ColorFilter.mode(
                                Colors.black,
                                BlendMode.srcIn,
                              ),
                            ),
                          ),
                          suffixIcon: InkWell(
                            onTap: () {
                              setState(() {
                                obscurePassword = !obscurePassword;
                              });
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: SvgPicture.asset(
                                obscurePassword
                                    ? 'assets/svg/eye_closed.svg'
                                    : 'assets/svg/eye_open.svg',
                                width: 13,
                                height: 13,
                                colorFilter: const ColorFilter.mode(
                                  Colors.black,
                                  BlendMode.srcIn,
                                ),
                              ),
                            ),
                          ),
                          filled: true,
                          fillColor: Colors.transparent,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(7),
                            borderSide: const BorderSide(color: Colors.black26),
                          ),
                        ),
                      ),

                      const SizedBox(height: 5),

                      // تأكيد كلمة المرور
                      TextField(
                        textAlign: TextAlign.right,
                        controller: confirmPasswordController,
                        obscureText: obscureConfirm,
                        decoration: InputDecoration(
                          hintText: 'Confirm password',
                          prefixIcon: Padding(
                            padding: const EdgeInsets.all(14),
                            child: SvgPicture.asset(
                              'assets/svg/password_icon.svg',
                              width: 13,
                              height: 13,
                              colorFilter: const ColorFilter.mode(
                                Colors.black,
                                BlendMode.srcIn,
                              ),
                            ),
                          ),
                          suffixIcon: InkWell(
                            onTap: () {
                              setState(() {
                                obscureConfirm = !obscureConfirm;
                              });
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: SvgPicture.asset(
                                obscureConfirm
                                    ? 'assets/svg/eye_closed.svg'
                                    : 'assets/svg/eye_open.svg',
                                width: 13,
                                height: 13,
                                colorFilter: const ColorFilter.mode(
                                  Colors.black,
                                  BlendMode.srcIn,
                                ),
                              ),
                            ),
                          ),
                          filled: true,
                          fillColor: Colors.transparent,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(7),
                            borderSide: const BorderSide(color: Colors.black26),
                          ),
                        ),
                      ),

                      const SizedBox(height: 22),

                      // زر إنشاء الحساب
                      SizedBox(
                        width: double.infinity,
                        height: 55,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.black,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(7),
                            ),
                          ),
                          onPressed: isLoading ? null : signUp,
                          child: isLoading
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2.5,
                                  ),
                                )
                              : const Text(
                                  'فتح حساب جديد',
                                  style: TextStyle(fontSize: 15),
                                ),
                        ),
                      ),

                      const SizedBox(height: 24),

                      const Text(
                        'هل لديك حساب بالفعل؟',
                        style: TextStyle(color: Colors.black87),
                      ),

                      const SizedBox(height: 6),

                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 60),
                        decoration: BoxDecoration(
                          color: const Color(0xFF988561),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: TextButton(
                          onPressed: isLoading
                              ? null
                              : () {
                                  Navigator.pushReplacement(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => const SignIn(),
                                    ),
                                  );
                                },
                          child: const Text(
                            'أنقُر لتسجيل الدخول',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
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
