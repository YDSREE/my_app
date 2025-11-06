import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'create_quote_screen.dart';
import 'edit_quote_screen.dart';
import 'login_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final quotesRef = FirebaseFirestore.instance.collection('quotes');

  void logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  bool _isAsset(String path) => path.startsWith('assets/');

  // ✅ Function to dynamically apply Google Fonts
  TextStyle getFontStyle({
    required String fontFamily,
    required Color color,
    required double fontSize,
    required double letterSpacing,
    required double wordSpacing,
    FontWeight fontWeight = FontWeight.w600,
  }) {
    switch (fontFamily.toLowerCase()) {
      case 'lato':
        return GoogleFonts.lato(
          color: color,
          fontSize: fontSize,
          fontWeight: fontWeight,
          letterSpacing: letterSpacing,
          wordSpacing: wordSpacing,
        );
      case 'poppins':
        return GoogleFonts.poppins(
          color: color,
          fontSize: fontSize,
          fontWeight: fontWeight,
          letterSpacing: letterSpacing,
          wordSpacing: wordSpacing,
        );
      case 'pacifico':
        return GoogleFonts.pacifico(
          color: color,
          fontSize: fontSize,
          fontWeight: fontWeight,
          letterSpacing: letterSpacing,
          wordSpacing: wordSpacing,
        );
      case 'open sans':
        return GoogleFonts.openSans(
          color: color,
          fontSize: fontSize,
          fontWeight: fontWeight,
          letterSpacing: letterSpacing,
          wordSpacing: wordSpacing,
        );
      case 'lobster':
        return GoogleFonts.lobster(
          color: color,
          fontSize: fontSize,
          fontWeight: fontWeight,
          letterSpacing: letterSpacing,
          wordSpacing: wordSpacing,
        );
      default:
        return GoogleFonts.roboto(
          color: color,
          fontSize: fontSize,
          fontWeight: fontWeight,
          letterSpacing: letterSpacing,
          wordSpacing: wordSpacing,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Quotes"),
        actions: [
          IconButton(
            onPressed: () => logout(context),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await Navigator.push<CreateQuoteResult?>(
            context,
            MaterialPageRoute(builder: (_) => const CreateQuoteScreen()),
          );

          if (result != null) {
            try {
              await quotesRef.add({
                'text': result.text,
                'author': result.author,
                'backgroundColor': result.backgroundColor.value,
                'backgroundImage': result.imageUrl,
                'textColor': result.textColor.value,
                'fontFamily': result.fontFamily,
                'fontSize': result.fontSize,
                'letterSpacing': result.letterSpacing,
                'wordSpacing': result.wordSpacing,
                'alignment': result.alignment.toString(),
                'createdAt': FieldValue.serverTimestamp(),
              });
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Quote saved successfully!')),
              );
            } catch (e) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Failed to save quote: $e')),
              );
            }
          }
        },
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: quotesRef.orderBy('createdAt', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return const Center(child: Text('No quotes yet'));
          }

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data();

              final text = data['text'] as String? ?? '';
              final author = data['author'] as String? ?? 'Unknown';
              final imageUrl = data['backgroundImage'] as String?;
              final fontFamily = data['fontFamily'] as String? ?? 'Roboto';
              final fontSize = (data['fontSize'] ?? 18.0).toDouble();
              final letterSpacing = (data['letterSpacing'] ?? 0.5).toDouble();
              final wordSpacing = (data['wordSpacing'] ?? 0.5).toDouble();

              final bgColor = Color(
                data['backgroundColor'] is int
                    ? data['backgroundColor']
                    : int.tryParse('${data['backgroundColor']}') ?? 0xFFFFFFFF,
              );

              final textColor = Color(
                data['textColor'] is int
                    ? data['textColor']
                    : int.tryParse('${data['textColor']}') ?? 0xFFFFFFFF,
              );

              // ✅ Restore alignment
              TextAlign textAlign = TextAlign.center;
              final alignStr = data['alignment']?.toString().split('.').last ?? 'center';
              switch (alignStr) {
                case 'left':
                  textAlign = TextAlign.left;
                  break;
                case 'right':
                  textAlign = TextAlign.right;
                  break;
                default:
                  textAlign = TextAlign.center;
              }

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                clipBehavior: Clip.hardEdge,
                elevation: 4,
                child: Container(
                  height: 200,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: imageUrl == null ? bgColor : null,
                    image: imageUrl != null
                        ? DecorationImage(
                            image: _isAsset(imageUrl)
                                ? AssetImage(imageUrl) as ImageProvider
                                : NetworkImage(imageUrl),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: Stack(
                    children: [
                      // Semi-transparent overlay
                      Container(color: Colors.black.withOpacity(0.25)),

                      // Centered quote text
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Flexible(
                                child: Text(
                                  text,
                                  textAlign: textAlign,
                                  style: getFontStyle(
                                    fontFamily: fontFamily,
                                    color: textColor,
                                    fontSize: fontSize,
                                    letterSpacing: letterSpacing,
                                    wordSpacing: wordSpacing,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                "- $author",
                                textAlign: textAlign,
                                style: getFontStyle(
                                  fontFamily: fontFamily,
                                  color: textColor.withOpacity(0.8),
                                  fontSize: 14,
                                  letterSpacing: 0.5,
                                  wordSpacing: 0.5,
                                  fontWeight: FontWeight.w400,
                                ).copyWith(fontStyle: FontStyle.italic),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Edit/Delete buttons
                      Positioned(
                        top: 4,
                        right: 4,
                        child: Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit,
                                  color: Colors.white, size: 20),
                              onPressed: () async {
                                final result =
                                    await Navigator.push<EditQuoteScreenResult?>(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => EditQuoteScreen(
                                      quoteId: doc.id,
                                      text: text,
                                      author: author,
                                      bgColor: bgColor,
                                      bgImage: imageUrl,
                                      fontColor: textColor,
                                      fontSize: fontSize,
                                      alignment: textAlign,
                                      fontFamily: fontFamily,
                                      letterSpacing: letterSpacing,
                                      wordSpacing: wordSpacing,
                                    ),
                                  ),
                                );

                                if (result != null) {
                                  setState(() {});
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content: Text('Quote updated!')),
                                  );
                                }
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete,
                                  color: Colors.white, size: 20),
                              onPressed: () async {
                                try {
                                  await quotesRef.doc(doc.id).delete();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content: Text('Quote deleted')),
                                  );
                                } catch (e) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                        content: Text('Delete failed: $e')),
                                  );
                                }
                              },
                            ),
                          ],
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
    );
  }
}


