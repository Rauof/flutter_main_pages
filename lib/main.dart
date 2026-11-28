import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:flutter_svg/svg.dart';
import 'package:flutter_template/pages/home_page.dart';
import 'package:flutter_template/pages/sign_in.dart';
import 'package:flutter_template/pages/sign_up.dart';

void main() async {
  WidgetsBinding widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);
  await Firebase.initializeApp();
  FlutterForegroundTask.init(
    androidNotificationOptions: AndroidNotificationOptions(
      channelId: 'keep_app_alive',
      channelName: 'Running Service',
      channelDescription: 'Keep app running on background',
      channelImportance: NotificationChannelImportance.LOW,
      priority: NotificationPriority.LOW,
    ),
    iosNotificationOptions: const IOSNotificationOptions(
      showNotification: false,
    ),
    foregroundTaskOptions: ForegroundTaskOptions(
      eventAction: ForegroundTaskEventAction.repeat(60000),
      autoRunOnBoot: false,
      allowWakeLock: true,
      allowWifiLock: true,
    ),
  );

  FlutterForegroundTask.startService(
    notificationTitle: 'App running on background',
    notificationText: 'always ready',
  );

  FlutterNativeSplash.remove();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final lightTheme = ThemeData(
      fontFamily: 'PortadaAra',
      scaffoldBackgroundColor: const Color(0xFFf6f6f6),
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF988561)),
    );

    final darkTheme = ThemeData(
      fontFamily: 'PortadaAra',
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF988561),
        brightness: Brightness.dark,
      ),
    );

    return MaterialApp(
      title: 'App name',
      debugShowCheckedModeBanner: false,
      theme: lightTheme,
      darkTheme: darkTheme,
      home: const Directionality(
        textDirection: TextDirection.rtl,
        // put TextDirection.ltr if you want
        child: MyStatefulWidget(),
      ),
    );
  }
}

class MyStatefulWidget extends StatefulWidget {
  const MyStatefulWidget({super.key});

  @override
  _MyStatefulWidgetState createState() => _MyStatefulWidgetState();
}

class _MyStatefulWidgetState extends State<MyStatefulWidget> {
  bool _isEmailVerified = false;

  Future<void> _checkEmailStatus() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      await user.reload();

      if (!mounted) return;

      setState(() {
        _isEmailVerified = user.emailVerified;
      });
    } else {
      if (!mounted) return;

      setState(() {
        _isEmailVerified = false;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _checkEmailStatus();
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return !_isEmailVerified
        ? Scaffold(
            body: Stack(
              children: [
                Positioned.fill(
                  child: Image.asset(
                    'assets/images/background.png',
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: double.infinity,
                  ),
                ),
                Column(
                  children: [
                    SizedBox(height: MediaQuery.sizeOf(context).height * 0.40),
                    SvgPicture.asset(
                      'assets/svg/app_logo.svg',
                      height: 75,
                      width: 75,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'App name',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 25.0,
                      ),
                    ),
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20.0),
                        child: RichText(
                          textAlign: TextAlign.center,
                          text: const TextSpan(
                            children: <TextSpan>[
                              TextSpan(
                                text: 'App name ',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontFamily: 'PortadaAra',
                                  color: Colors.black,
                                ),
                              ),
                              TextSpan(
                                style: TextStyle(
                                  color: Colors.black,
                                  fontFamily: 'PortadaAra',
                                ),
                                text: 'App description',
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
                      child: SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.pop(context);
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (c) => const SignIn()),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            elevation: 0,
                            backgroundColor: Colors.transparent,
                            foregroundColor: Colors.black,
                            side: const BorderSide(
                              color: Colors.black,
                              width: 1,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                          child: const Text('Sign in'),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.pop(context);
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (c) => const SignUp()),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.black,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                          child: const Text('Create new account'),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          )
        : const HomePage();
  }
}
