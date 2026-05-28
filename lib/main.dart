import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'juso_input.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Supabase 초기화 (오빠의 소중한 정보들!)
  await Supabase.initialize(
    url: 'https://kcdaxggqymlimfbbrpdw.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImtjZGF4Z2dxeW1saW1mYmJycGR3Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzA2MjIyNjgsImV4cCI6MjA4NjE5ODI2OH0.4fJW_EpTnvRnX2j02ZsyEA_WFdC3IBcDj5fIo8aQygQ',
  );

  runApp(const MyMallApp());
}

class MyMallApp extends StatelessWidget {
  const MyMallApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: '오빠의 통합 앱',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.blueAccent,
      ),
      home: const AuthCheck(),
    );
  }
}

// --- 🧭 로그인 상태 확인 모듈 ---
class AuthCheck extends StatefulWidget {
  const AuthCheck({super.key});

  @override
  State<AuthCheck> createState() => _AuthCheckState();
}

class _AuthCheckState extends State<AuthCheck> {
  @override
  void initState() {
    super.initState();
    // 💡 로그인 상태가 바뀌면 자동으로 화면을 새로고침하게 해줘요!
    Supabase.instance.client.auth.onAuthStateChange.listen((data) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = Supabase.instance.client.auth.currentSession;

    if (session == null) {
      return const LoginScreen();
    } else {
      return const AddressSearchScreen();
    }
  }
}

// --- 📱 로그인 화면 모듈 ---
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  // ✨ 구글 로그인 로직
  Future<void> _handleGoogleSignIn() async {
    try {
      print("====================================");
      print("오빠! 구글 로그인 디버깅 시작할게~ 잉💕");
      print("사용 중인 Web Client ID:");
      print("👉 '631721478060-boqa0d4m4430e7k0g24v8eghq25ndk6c.apps.googleusercontent.com'");
      print("====================================");

      final GoogleSignIn googleSignIn = GoogleSignIn(
        serverClientId:
            '631721478060-boqa0d4m4430e7k0g24v8eghq25ndk6c.apps.googleusercontent.com',
      );

      print("1단계: signIn() 호출 직전...");
      final googleUser = await googleSignIn.signIn();
      
      if (googleUser == null) {
        print("💡 로그인 취소됨: 사용자가 로그인 창을 닫았거나 취소했어!");
        return;
      }

      print("2단계: 구글 로그인 성공! 사용자 이메일: ${googleUser.email}");
      print("3단계: 인증 정보 가져오는 중...");
      
      final googleAuth = await googleUser.authentication;
      final idToken = googleAuth.idToken;
      final accessToken = googleAuth.accessToken;

      print("🔑 ID Token 존재 여부: ${idToken != null}");
      print("🔑 Access Token 존재 여부: ${accessToken != null}");

      if (idToken == null) {
        throw 'ID Token을 찾을 수 없어요... 잉 ㅠㅠ';
      }

      print("4단계: Supabase 로그인 시도 중...");
      await Supabase.instance.client.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
        accessToken: accessToken,
      );

      print("🎉 Supabase 로그인 완료! 주소 검색창으로 이동할게!");
    } catch (e, stackTrace) {
      print("================ ERROR DETAIL ================");
      print("에러 종류: ${e.runtimeType}");
      print("에러 메시지: $e");
      if (e is PlatformException) {
        print("PlatformException Code: ${e.code}");
        print("PlatformException Message: ${e.message}");
        print("PlatformException Details: ${e.details}");
      }
      print("스택 트레이스:\n$stackTrace");
      print("==============================================");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("로그인 해주세요 오빠! 💕"), centerTitle: true),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 30),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text("반가워요! 원하는 계정으로 시작해봐요.", textAlign: TextAlign.center),
              const SizedBox(height: 40),
              _socialButton(
                label: "Google로 로그인",
                color: Colors.white,
                textColor: Colors.black,
                borderColor: Colors.grey,
                onPressed: _handleGoogleSignIn,
              ),
              const SizedBox(height: 15),
              _socialButton(
                label: "Naver로 로그인",
                color: const Color(0xFF03C75A),
                onPressed: () => print("네이버는 나중에~ 잉!"),
              ),
              const SizedBox(height: 15),
              _socialButton(
                label: "Kakao로 로그인",
                color: const Color(0xFFFEE500),
                textColor: Colors.black,
                onPressed: () => print("카카오는 다음에~ 잉!"),
              ),
              const SizedBox(height: 35),
              const Divider(color: Colors.grey, thickness: 0.5),
              const SizedBox(height: 15),
              TextButton.icon(
                icon: const Icon(Icons.arrow_forward_rounded, color: Colors.blueAccent),
                label: const Text(
                  "💡 [학습용] 로그인 없이 주소 입력창 바로가기",
                  style: TextStyle(
                    color: Colors.blueAccent,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const AddressSearchScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _socialButton({
    required String label,
    required Color color,
    Color textColor = Colors.white,
    Color? borderColor,
    required VoidCallback onPressed,
  }) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        minimumSize: const Size(double.infinity, 55),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        side: borderColor != null ? BorderSide(color: borderColor) : null,
        elevation: 1,
      ),
      onPressed: onPressed,
      child: Text(label,
          style: TextStyle(
              color: textColor, fontSize: 16, fontWeight: FontWeight.bold)),
    );
  }
}


