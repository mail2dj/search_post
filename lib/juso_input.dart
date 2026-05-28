import 'package:flutter/material.dart';
import 'package:daum_postcode_view/daum_postcode_view.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AddressSearchScreen extends StatefulWidget {
  const AddressSearchScreen({super.key});

  @override
  State<AddressSearchScreen> createState() => _AddressSearchScreenState();
}

class _AddressSearchScreenState extends State<AddressSearchScreen> {
  String _postCode = '';
  String _address = '';
  final TextEditingController _detailController = TextEditingController();

  // 🔍 주소 검색
  void _searchAddress() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DaumPostcodeView(
          onComplete: (model) => Navigator.pop(context, model),
        ),
      ),
    );

    if (result != null) {
      setState(() {
        _postCode = result.zonecode ?? '';
        _address = result.address ?? '';
      });
    }
  }

  // ✅ 데이터 전송 타겟 결정 (컨펌 팝업)
  void _confirmAndSend() {
    if (_address.isEmpty) return;

    String detail = _detailController.text.trim();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("🚚 배송지를 여기로 할까?"),
        content: Text("[$_postCode]\n$_address\n$detail\n\n이 정보로 저장할게!"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("수정"),
          ),
          ElevatedButton(
            onPressed: () async {
              print("서버로 쏘는 데이터: $_postCode, $_address, $detail");

              try {
                String? userId = Supabase.instance.client.auth.currentUser?.id;

                // 💡 [임시 우회용] 로그인이 안 되어 있는 경우, profile 테이블에서 기존 사용자 ID를 조회해 제약조건을 만족시킵니다.
                if (userId == null) {
                  print("💡 테스트 모드: 로그인이 되어있지 않아 profile 테이블에서 임시 사용자 ID를 조회합니다...");
                  final profileData = await Supabase.instance.client
                      .from('profile')
                      .select('id')
                      .limit(1)
                      .maybeSingle();
                  userId = profileData?['id'];
                  print("💡 사용될 임시 사용자 ID: $userId");
                }

                if (userId == null) {
                  throw '데이터베이스의 profile 테이블이 비어있어 주소를 연결할 사용자를 찾을 수 없습니다. 먼저 최소 1회 이상 로그인한 흔적이 있어야 합니다!';
                }

                await Supabase.instance.client.from('address').insert({
                  'zip_code': _postCode,
                  'address_main': _address,
                  'address_detail': detail,
                  'user_id': userId,
                  'created_at': DateTime.now().toIso8601String(),
                });

                if (!mounted) return;
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("성공적으로 저장됐어! 오빠 짱! 😎")),
                );
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text("저장 중 오류 발생: $e")),
                );
              }
            },
            child: const Text("응, 저장해!"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text("주소 입력"),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await Supabase.instance.client.auth.signOut();
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            if (user != null) ...[
              Text("반가워요, ${user.email}님! 👋",
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
            ],
            Row(
              children: [
                Expanded(
                  child: _displayBox(_postCode.isEmpty ? "우편번호" : _postCode),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: _searchAddress,
                  child: const Text("찾기"),
                ),
              ],
            ),
            const SizedBox(height: 15),
            _displayBox(_address.isEmpty ? "검색한 주소가 여기에 나와요" : _address),
            const SizedBox(height: 15),
            TextField(
              controller: _detailController,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(horizontal: 10),
                hintText: "상세주소를 입력해주세요",
              ),
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: _confirmAndSend,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueAccent,
                  foregroundColor: Colors.white,
                ),
                child: const Text("입력 완료", style: TextStyle(fontSize: 18)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _displayBox(String text) => Container(
        height: 50,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          text,
          style: TextStyle(
              color: text.contains("주소") || text.contains("우편번호")
                  ? Colors.grey
                  : Colors.black),
        ),
      );
}
