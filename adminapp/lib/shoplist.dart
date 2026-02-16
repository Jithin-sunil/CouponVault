import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

class AdminShopList extends StatefulWidget {
  const AdminShopList({super.key});

  @override
  State<AdminShopList> createState() => _AdminShopListState();
}

class _AdminShopListState extends State<AdminShopList> {
  final Color _brandColor = const Color(0xFF009ADE);
  final Color _bgPrimary = Colors.white;
  final Color _inputBg = const Color(0xFFF5F7F9);
  String searchQuery = "";
  final TextEditingController _searchController = TextEditingController();

  Future<void> _makeCall(String? phoneNumber) async {
    if (phoneNumber == null || phoneNumber.isEmpty) return;
    final Uri url = Uri.parse('tel:$phoneNumber');
    if (await canLaunchUrl(url)) await launchUrl(url);
  }

  // --- 1. CORE LOGIC: ASSIGN RANGE (Clean Logic) ---
  Future<void> _assignRange(
    String shopId,
    String prefix,
    int start,
    int end,
  ) async {
    final firestore = FirebaseFirestore.instance;

    try {
      await firestore.runTransaction((transaction) async {
        // READ PHASE
        for (int i = start; i <= end; i++) {
          String code = "$prefix$i";
          DocumentReference masterRef = firestore
              .collection('coupons')
              .doc(code);
          DocumentSnapshot snap = await transaction.get(masterRef);

          if (!snap.exists) throw "Coupon '$code' not in inventory.";
          if (snap['status'] == 'assigned')
            throw "Coupon '$code' already taken.";
        }

        // WRITE PHASE
        for (int i = start; i <= end; i++) {
          String code = "$prefix$i";

          // Master: Just change status
          transaction.update(firestore.collection('coupons').doc(code), {
            'status': 'assigned',
          });

          // Assign Table: Link code to shopId
          transaction.set(firestore.collection('assigned_coupons').doc(code), {
            'coupon_code': code,
            'shop_id': shopId,
            'assignedAt': FieldValue.serverTimestamp(),
            'status': 'unused',
          });
        }
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Range Assigned Successfully!"),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error: $e"),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  // --- 2. DIALOGS ---
  void _manageCouponsDialog(
    BuildContext context,
    String shopId,
    String shopName,
  ) {
    showDialog(
      context: context,
      builder: (context) => DefaultTabController(
        length: 2,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          contentPadding: EdgeInsets.zero,
          content: SizedBox(
            width: 400,
            height: 500,
            child: Column(
              children: [
                TabBar(
                  labelColor: _brandColor,
                  indicatorColor: _brandColor,
                  tabs: const [
                    Tab(text: "Assigned"),
                    Tab(text: "Assign New"),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    children: [_buildHistory(shopId), _buildForm(shopId)],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHistory(String shopId) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('assigned_coupons')
          .where('shop_id', isEqualTo: shopId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        if (snapshot.data!.docs.isEmpty)
          return const Center(child: Text("Empty list."));

        return ListView.builder(
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            var doc = snapshot.data!.docs[index];
            return ListTile(
              title: Text(
                doc['coupon_code'],
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              trailing: IconButton(
                icon: const Icon(
                  LucideIcons.trash2,
                  color: Colors.redAccent,
                  size: 18,
                ),
                onPressed: () => _removeCoupon(doc['coupon_code']),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _removeCoupon(String code) async {
    // 1. Remove from link table
    await FirebaseFirestore.instance
        .collection('assigned_coupons')
        .doc(code)
        .delete();
    // 2. Reset master table status
    await FirebaseFirestore.instance.collection('coupons').doc(code).update({
      'status': 'active',
    });
  }

  Widget _buildForm(String shopId) {
    final pCtrl = TextEditingController();
    final sCtrl = TextEditingController();
    final eCtrl = TextEditingController();
    bool isProcessing = false;

    return StatefulBuilder(
      builder: (context, setInternalState) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: pCtrl,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(labelText: "Prefix (e.g. MUV)"),
            ),
            SizedBox(height: 10,),
            TextField(
              controller: sCtrl,
              decoration: const InputDecoration(labelText: "Start No."),
              keyboardType: TextInputType.number,
            ),
             SizedBox(height: 10,),
            TextField(
              controller: eCtrl,
              decoration: const InputDecoration(labelText: "End No."),
              keyboardType: TextInputType.number,
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: isProcessing
                    ? null
                    : () async {
                        if (sCtrl.text.isEmpty || eCtrl.text.isEmpty) return;
                        setInternalState(() => isProcessing = true);
                        await _assignRange(
                          shopId,
                          pCtrl.text.trim().toUpperCase(),
                          int.parse(sCtrl.text),
                          int.parse(eCtrl.text),
                        );
                        if (mounted) Navigator.pop(context);
                      },
                child: isProcessing
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text("ASSIGN NOW"),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgPrimary,
      appBar: AppBar(
        title: Text(
          "Shop Directory",
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            color: Colors.black,
          ),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              onChanged: (v) => setState(() => searchQuery = v.toLowerCase()),
              decoration: InputDecoration(
                hintText: "Search shops...",
                prefixIcon: Icon(LucideIcons.search, color: _brandColor),
                filled: true,
                fillColor: _inputBg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('shop')
                  .where('status', isNotEqualTo: 'blocked')
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData)
                  return const Center(child: CircularProgressIndicator());
                final docs = snapshot.data!.docs
                    .where(
                      (d) => d['shop_name'].toString().toLowerCase().contains(
                        searchQuery,
                      ),
                    )
                    .toList();

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    var data = docs[index].data() as Map<String, dynamic>;
                    return Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          children: [
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: CircleAvatar(
                                backgroundColor: _brandColor.withOpacity(0.1),
                                child: Icon(
                                  LucideIcons.store,
                                  color: _brandColor,
                                ),
                              ),
                              title: Text(
                                data['shop_name'] ?? "Shop",
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(
                                "Owner: ${data['owner_name'] ?? 'N/A'}",
                              ),
                              trailing: Wrap(
                                children: [
                                  IconButton(
                                    icon: const Icon(
                                      LucideIcons.phone,
                                      color: Colors.green,
                                      size: 20,
                                    ),
                                    onPressed: () => _makeCall(data['contact']),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      LucideIcons.userX,
                                      color: Colors.redAccent,
                                      size: 20,
                                    ),
                                    onPressed: () => _blockShop(
                                      docs[index].id,
                                      data['shop_name'],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: () => _manageCouponsDialog(
                                  context,
                                  docs[index].id,
                                  data['shop_name'] ?? "",
                                ),
                                icon: const Icon(LucideIcons.ticket, size: 16),
                                label: const Text("MANAGE INVENTORY"),
                              ),
                            ),
                          ],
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
    );
  }

  void _blockShop(String id, String? name) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Block Shop?"),
        content: Text("Confirm blocking '${name ?? 'this shop'}'?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () {
              FirebaseFirestore.instance.collection('shop').doc(id).update({
                'status': 'blocked',
              });
              Navigator.pop(ctx);
            },
            child: const Text("Block", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
