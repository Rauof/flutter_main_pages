import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with SingleTickerProviderStateMixin {
  bool loading = true;

  double get iconWidth => MediaQuery.sizeOf(context).width / 75;
  double get iconHeight => MediaQuery.sizeOf(context).height / 75;

  List<Map<dynamic, dynamic>> _itemsList = [];

  final DatabaseReference _databaseRef = FirebaseDatabase.instance.ref('main');

  void displaySnackBar(String msg, Color color) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(msg), backgroundColor: color));
  }

  @override
  void initState() {
    super.initState();
    _listenHomePageRealtime();
  }

  void _listenHomePageRealtime() {
    _databaseRef.child('home_page').onValue.listen((event) async {
      if (event.snapshot.value != null) {
        final Map<dynamic, dynamic> data =
            event.snapshot.value as Map<dynamic, dynamic>;
        final List<Map<dynamic, dynamic>> tmp = [];
        data.forEach((key, value) {
          final map = Map<dynamic, dynamic>.from(value);
          map['id'] = key;
          tmp.add(map);
        });
        // تحديث الواجهة
        setState(() {
          _itemsList = tmp;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F8),

      body: SafeArea(
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 7),

                // ===== المنشورات =====
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _itemsList.length,
                  itemBuilder: (context, index) {
                    final item = _itemsList[index];

                    return Column(
                      children: [
                        Card(
                          color: Colors.transparent,
                          elevation: 0,
                          margin: const EdgeInsets.symmetric(
                            horizontal: 2,
                            vertical: 5,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(7),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(0, 0, 0, 0),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 0.0,
                                      ),
                                      child: GestureDetector(
                                        onTap: () {
                                          // do what you want to happen when the user click on the item
                                        },
                                      ),
                                    ),

                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            (item['source'] ?? '').toString(),
                                            style: TextStyle(
                                              fontSize:
                                                  MediaQuery.sizeOf(
                                                    context,
                                                  ).height /
                                                  55,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            (item['dateOfPost'] ?? '')
                                                .toString(),
                                            style: TextStyle(
                                              fontSize:
                                                  MediaQuery.sizeOf(
                                                    context,
                                                  ).height /
                                                  80,
                                              color: Colors.black54,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                    // ===== زر المفضلة =====
                                  ],
                                ),
                              ),

                              const SizedBox(height: 7),

                              // ===== صف الأزرار السفلي =====
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Padding(
                                  padding: const EdgeInsets.only(
                                    right: 0,
                                    bottom: 0,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (index != _itemsList.length - 1)
                          const Divider(
                            color: Color(0x50000000),
                            thickness: 0.9,
                            indent: 0,
                            endIndent: 0,
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
