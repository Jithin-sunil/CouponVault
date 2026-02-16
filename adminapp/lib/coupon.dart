import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class CouponPage extends StatefulWidget {
  const CouponPage({super.key});

  @override
  State<CouponPage> createState() => _CouponPageState();
}

class _CouponPageState extends State<CouponPage> {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;
  bool isLoading = false;
  String searchQuery = "";
  final TextEditingController _searchController = TextEditingController();

  final Color _brandColor = const Color(0xFF009ADE);
  final Color _bgPrimary = Colors.white;

  // --- 1. CORE LOGIC: BULK GENERATE ---
  Future<void> _generateCoupons(String prefix, int start, int end) async {
    setState(() => isLoading = true);
    try {
      WriteBatch batch = firestore.batch();
      int operationCount = 0;
      int totalAdded = 0;

      for (int i = start; i <= end; i++) {
        String fullCode = "$prefix$i";
        DocumentReference ref = firestore.collection('coupons').doc(fullCode);

        batch.set(ref, {
          'code': fullCode,
          'status': 'active', // Important for your AdminShopList check
          'created_at': FieldValue.serverTimestamp(),
        });

        operationCount++;
        totalAdded++;

        // Firestore batch limit is 500 writes
        if (operationCount >= 500) {
          await batch.commit();
          batch = firestore.batch();
          operationCount = 0;
        }
      }

      if (operationCount > 0) await batch.commit();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Generated $totalAdded coupons successfully"),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      debugPrint("Generation Error: $e");
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  // --- 2. UI: GENERATION DIALOG ---
  void _showBulkGenerateDialog() {
    final prefixCtrl = TextEditingController();
    final startCtrl = TextEditingController();
    final endCtrl = TextEditingController();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          "Generate Coupons",
          style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: prefixCtrl,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(labelText: "Prefix (e.g. MUV)"),
            ),
            SizedBox(height: 10),
            TextField(
              controller: startCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: "Start Number"),
            ),
            SizedBox(height: 10),
            TextField(
              controller: endCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: "End Number"),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () {
              int? s = int.tryParse(startCtrl.text);
              int? e = int.tryParse(endCtrl.text);
              if (s != null && e != null && s <= e) {
                Navigator.pop(ctx);
                _generateCoupons(prefixCtrl.text.trim().toUpperCase(), s, e);
              }
            },
            child: const Text("Generate"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgPrimary,
      appBar: AppBar(
        backgroundColor: _bgPrimary,
        elevation: 0,
        centerTitle: true,
        title: Text(
          "Inventory Manager",
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            color: Colors.black,
          ),
        ),
      ),
      body: Stack(
        children: [
          Column(
            children: [
              // Search and Add Header
              Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  children: [
                    TextField(
                      controller: _searchController,
                      onChanged: (v) =>
                          setState(() => searchQuery = v.toUpperCase()),
                      decoration: InputDecoration(
                        hintText: "Search Coupon Code...",
                        prefixIcon: const Icon(LucideIcons.search),
                        filled: true,
                        fillColor: const Color(0xFFF5F7F9),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 15),
                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: ElevatedButton.icon(
                        onPressed: isLoading ? null : _showBulkGenerateDialog,
                        icon: const Icon(LucideIcons.plus),
                        label: const Text("BULK GENERATE NEW RANGE"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _brandColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Coupon List
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: firestore
                      .collection('coupons')
                      .orderBy('created_at', descending: true)
                      .limit(100) // Show last 100 for speed
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData)
                      return const Center(child: CircularProgressIndicator());

                    // Client side search filter
                    final docs = snapshot.data!.docs.where((doc) {
                      return doc['code'].toString().contains(searchQuery);
                    }).toList();

                    if (docs.isEmpty)
                      return const Center(
                        child: Text("No coupons match your search"),
                      );

                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        var data = docs[index].data() as Map<String, dynamic>;
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: Icon(
                              LucideIcons.ticket,
                              color: data['status'] == 'assigned'
                                  ? Colors.grey
                                  : Colors.blue,
                            ),
                            title: Text(
                              data['code'] ?? "",
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            trailing: Text(
                              data['status'].toString().toUpperCase(),
                              style: TextStyle(
                                fontSize: 10,
                                color: data['status'] == 'assigned'
                                    ? Colors.orange
                                    : Colors.green,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
          if (isLoading)
            Container(
              color: Colors.black45,
              child: const Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
            ),
        ],
      ),
    );
  }
}
