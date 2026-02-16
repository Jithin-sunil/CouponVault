import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class ShopInventoryPage extends StatefulWidget {
  const ShopInventoryPage({super.key});

  @override
  State<ShopInventoryPage> createState() => _ShopInventoryPageState();
}

class _ShopInventoryPageState extends State<ShopInventoryPage> {
  final Color _brandColor = const Color(0xFF009ADE);
  final Color _bgPrimary = Colors.white;

  @override
  Widget build(BuildContext context) {
    final String? shopId = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: _bgPrimary,
      appBar: AppBar(
        backgroundColor: _bgPrimary,
        elevation: 0,
        centerTitle: true,
        title: Text(
          "My Inventory",
          style: GoogleFonts.poppins(
            color: Colors.black,
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
      ),
      body: shopId == null
          ? const Center(child: Text("Access Denied"))
          : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('assigned_coupons')
                  .where('shop_id', isEqualTo: shopId)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(
                    child: CircularProgressIndicator(color: _brandColor),
                  );
                }

                final docs = snapshot.data?.docs ?? [];
                int total = docs.length;
                int used = docs.where((d) => d['status'] == 'used').length;
                int remaining = total - used;

                return Column(
                  children: [
                    // --- SUMMARY CARDS ---
                    Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Row(
                        children: [
                          _buildStatCard(
                            "Total",
                            total.toString(),
                            Colors.blue,
                          ),
                          const SizedBox(width: 12),
                          _buildStatCard("Sold", used.toString(), Colors.green),
                          const SizedBox(width: 12),
                          _buildStatCard(
                            "Remaining",
                            remaining.toString(),
                            Colors.orange,
                          ),
                        ],
                      ),
                    ),

                    const Divider(height: 1),

                    // --- COUPON LIST ---
                    Expanded(
                      child: docs.isEmpty
                          ? Center(
                              child: Text(
                                "No coupons assigned to your shop",
                                style: GoogleFonts.poppins(color: Colors.grey),
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(20),
                              itemCount: docs.length,
                              itemBuilder: (context, index) {
                                var data =
                                    docs[index].data() as Map<String, dynamic>;
                                bool isUsed = data['status'] == 'used';

                                return Container(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: isUsed
                                          ? Colors.grey.shade100
                                          : _brandColor.withOpacity(0.1),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            data['coupon_code'] ?? "",
                                            style: GoogleFonts.poppins(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 16,
                                              color: isUsed
                                                  ? Colors.grey
                                                  : Colors.black,
                                            ),
                                          ),
                                          Text(
                                            isUsed
                                                ? "Status: Sold"
                                                : "Status: Available",
                                            style: GoogleFonts.poppins(
                                              fontSize: 12,
                                              color: isUsed
                                                  ? Colors.grey
                                                  : Colors.green,
                                              fontWeight: isUsed
                                                  ? FontWeight.normal
                                                  : FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                      Icon(
                                        isUsed
                                            ? LucideIcons.check
                                            : LucideIcons.ticket,
                                        color: isUsed
                                            ? Colors.grey
                                            : _brandColor,
                                        size: 20,
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            ),
    );
  }

  Widget _buildStatCard(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.1)),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 10,
                fontWeight: FontWeight.w500,
                color: color.withOpacity(0.7),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
