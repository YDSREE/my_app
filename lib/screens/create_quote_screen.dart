import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cross_file/cross_file.dart';
import 'choose_theme_screen.dart';

/// Data model returned when user saves a quote
class CreateQuoteResult {
  final String text;
  final String author;
  final Color backgroundColor;
  final String? imageUrl;
  final String fontFamily;
  final double fontSize;
  final double letterSpacing;
  final TextAlign alignment;
  final double wordSpacing;
  final Color textColor;

  CreateQuoteResult({
    required this.text,
    required this.author,
    required this.backgroundColor,
    required this.imageUrl,
    required this.fontFamily,
    required this.fontSize,
    required this.alignment,
    required this.letterSpacing,
    required this.wordSpacing,
    required this.textColor,
  });
}

class CreateQuoteScreen extends StatefulWidget {
  final String? quoteId;
  const CreateQuoteScreen({Key? key, this.quoteId}) : super(key: key);

  @override
  State<CreateQuoteScreen> createState() => _CreateQuoteScreenState();
}

class _CreateQuoteScreenState extends State<CreateQuoteScreen> {
  final _textController = TextEditingController();
  final _authorController = TextEditingController();

  // --- Quote Style Variables ---
  Color _bgColor = Colors.white;
  String? _bgImage;
  String _fontFamily = 'Roboto';
  double _fontSize = 22.0;
  double _letterSpacing = 0.0;
  double _wordSpacing = 0.0;
  double _lineHeight = 1.2;
  TextAlign _textAlign = TextAlign.center;
  Color _fontColor = Colors.black;
  bool _isBold = false;
  bool _isItalic = false;

  final ScreenshotController _screenshotController = ScreenshotController();
  bool _isLoading = false;

  final List<String> _fonts = [
    'Roboto',
    'Merriweather',
    'Lobster',
    'PlayfairDisplay',
    'Montserrat'
  ];

  final List<Color> _colors = [
    Colors.white,
    Colors.black,
    Colors.red,
    Colors.orange,
    Colors.yellow,
    Colors.green,
    Colors.blue,
    Colors.purple,
    Colors.pink,
    Colors.brown,
    Colors.grey,
  ];

  bool _isAsset(String path) => path.startsWith('assets/');

  @override
  void initState() {
    super.initState();
    if (widget.quoteId != null) _loadQuote(widget.quoteId!);
  }

  /// 🔹 Load existing quote data from Firestore
  Future<void> _loadQuote(String id) async {
    setState(() => _isLoading = true);
    try {
      final doc =
          await FirebaseFirestore.instance.collection('quotes').doc(id).get();
      if (doc.exists) _applyQuoteToFields(doc.data()!);
    } catch (e) {
      Fluttertoast.showToast(msg: 'Failed to load quote: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  /// 🔹 Apply Firestore data to UI fields
  void _applyQuoteToFields(Map<String, dynamic> data) {
    _textController.text = data['text'] ?? '';
    _authorController.text = data['author'] ?? '';
    _bgColor = Color(data['backgroundColor'] ?? 0xFFFFFFFF);
    _bgImage = data['backgroundImage'];
    _fontFamily = data['fontFamily'] ?? 'Roboto';
    _fontSize = (data['fontSize'] ?? 22.0).toDouble();
    _letterSpacing = (data['letterSpacing'] ?? 0.0).toDouble();
    _wordSpacing = (data['wordSpacing'] ?? 0.0).toDouble();
    _lineHeight = (data['lineHeight'] ?? 1.2).toDouble();
    _textAlign = TextAlign.values.firstWhere(
      (a) => a.toString() == data['textAlign'],
      orElse: () => TextAlign.center,
    );
    _fontColor = Color(data['fontColor'] ?? 0xFF000000);
    _isBold = data['isBold'] ?? false;
    _isItalic = data['isItalic'] ?? false;
    setState(() {});
  }

  /// 🔹 Upload image to Firebase Storage
  Future<String?> _uploadImage(File file) async {
    try {
      final ref = FirebaseStorage.instance
          .ref()
          .child('quote_backgrounds/${DateTime.now().millisecondsSinceEpoch}.jpg');
      await ref.putFile(file);
      return await ref.getDownloadURL();
    } catch (e) {
      Fluttertoast.showToast(msg: 'Image upload failed: $e');
      return null;
    }
  }

  /// 🔹 Choose a background image from theme selector
  Future<void> _chooseTheme() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ChooseThemeScreen()),
    );

    if (result != null && mounted) {
      if (result is String) {
        if (!_isAsset(result)) {
          final url = await _uploadImage(File(result));
          if (url != null) setState(() => _bgImage = url);
        } else {
          setState(() => _bgImage = result);
        }
      } else if (result is Map<String, dynamic>) {
        setState(() {
          _bgImage = result['bgImage'];
          _fontColor = result['fontColor'] ?? _fontColor;
        });
      }
    }
  }

  /// 🔹 Build text preview area
  Widget _buildPreview() {
    final text = _textController.text.isEmpty ? 'Your quote...' : _textController.text;
    final author = _authorController.text.isEmpty ? '' : '\n— ${_authorController.text}';

    return GestureDetector(
      onTap: _showTextOptions,
      child: Screenshot(
        controller: _screenshotController,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _bgImage == null ? _bgColor : null,
            image: _bgImage != null
                ? DecorationImage(
                    image: _isAsset(_bgImage!)
                        ? AssetImage(_bgImage!) as ImageProvider
                        : NetworkImage(_bgImage!) as ImageProvider,
                    fit: BoxFit.cover,
                  )
                : null,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: SingleChildScrollView(
              child: Text.rich(
                TextSpan(
                  text: text,
                  style: _previewTextStyle(),
                  children: [
                    TextSpan(
                      text: author,
                      style: _previewTextStyle(size: _fontSize * 0.8)
                          .copyWith(fontStyle: FontStyle.italic),
                    ),
                  ],
                ),
                textAlign: _textAlign,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Text styling logic
  TextStyle _previewTextStyle({double? size, Color? color}) {
    final base = TextStyle(
      fontSize: size ?? _fontSize,
      letterSpacing: _letterSpacing,
      wordSpacing: _wordSpacing,
      height: _lineHeight,
      fontWeight: _isBold ? FontWeight.bold : FontWeight.normal,
      fontStyle: _isItalic ? FontStyle.italic : FontStyle.normal,
      color: color ?? _fontColor,
    );
    switch (_fontFamily.toLowerCase()) {
      case 'merriweather':
        return GoogleFonts.merriweather(textStyle: base);
      case 'lobster':
        return GoogleFonts.lobster(textStyle: base);
      case 'playfairdisplay':
        return GoogleFonts.playfairDisplay(textStyle: base);
      case 'montserrat':
        return GoogleFonts.montserrat(textStyle: base);
      default:
        return GoogleFonts.roboto(textStyle: base);
    }
  }

  /// Save quote to Firestore
  Future<void> _saveQuote() async {
    final id = widget.quoteId ?? DateTime.now().millisecondsSinceEpoch.toString();

    final quote = {
      'text': _textController.text,
      'author': _authorController.text.isEmpty ? 'Unknown' : _authorController.text,
      'backgroundColor': _bgColor.value,
      'backgroundImage': _bgImage,
      'fontFamily': _fontFamily,
      'fontSize': _fontSize,
      'letterSpacing': _letterSpacing,
      'wordSpacing': _wordSpacing,
      'lineHeight': _lineHeight,
      'textAlign': _textAlign.toString(),
      'fontColor': _fontColor.value,
      'isBold': _isBold,
      'isItalic': _isItalic,
      'createdAt': FieldValue.serverTimestamp(),
      
    };

    try {
      if (widget.quoteId != null) {
        await FirebaseFirestore.instance.collection('quotes').doc(id).update(quote);
      } else {
        await FirebaseFirestore.instance.collection('quotes').doc(id).set(quote);
      }

      Fluttertoast.showToast(msg: 'Quote saved!');

      Navigator.pop(
        context,
        CreateQuoteResult(
          text: _textController.text,
          author: _authorController.text.isEmpty ? 'Unknown' : _authorController.text,
          backgroundColor: _bgColor,
          imageUrl: _bgImage,
          fontFamily: _fontFamily,
          fontSize: _fontSize,
          letterSpacing: _letterSpacing,
          alignment: _textAlign, 
          wordSpacing: _wordSpacing,
          textColor: _fontColor,
        ),
      );
    } catch (e) {
      Fluttertoast.showToast(msg: 'Error saving quote: $e');
    }
  }

  /// 🔹 Share the quote as an image
  Future<void> _shareQuote() async {
    final bytes = await _screenshotController.capture();
    if (bytes == null) return;
    final dir = await getTemporaryDirectory();
    final file = await File('${dir.path}/quote.png').writeAsBytes(bytes);
    await Share.shareXFiles([XFile(file.path)], text: _textController.text);
  }

  ///  Bottom sheet for text customization
  Future<void> _showTextOptions() async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ElevatedButton.icon(
                  onPressed: _chooseTheme,
                  icon: const Icon(Icons.image),
                  label: const Text("Choose Background Image"),
                ),
                const SizedBox(height: 12),

                // Background color picker
                _buildColorPicker("Background Color", _bgColor,
                    (c) => setState(() => _bgColor = c)),

                // Font picker
                _buildFontPicker(),

                // Font color picker
                _buildColorPicker("Font Color", _fontColor,
                    (c) => setState(() => _fontColor = c)),

                // Font size slider
                _buildSlider("Font Size", _fontSize, 12, 60,
                    (v) => setState(() => _fontSize = v)),

                // Line height slider
                _buildSlider("Line Spacing", _lineHeight, 0.8, 3.0,
                    (v) => setState(() => _lineHeight = v)),

                // Alignment toggle
                _buildAlignmentButtons(),

                const SizedBox(height: 16),
                ElevatedButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Done')),
              ],
            ),
          ),
        );
      },
    );
  }

  // Helper Widgets for Bottom Sheet ---
  Widget _buildColorPicker(String label, Color selected, Function(Color) onChange) {
    return Row(
      children: [
        Expanded(child: Text(label)),
        DropdownButton<Color>(
          value: selected,
          items: _colors
              .map((c) => DropdownMenuItem(
                    value: c,
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: c,
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ))
              .toList(),
          onChanged: (c) => onChange(c!),
        ),
      ],
    );
  }

  Widget _buildFontPicker() {
    return Row(
      children: [
        const Expanded(child: Text('Font')),
        DropdownButton<String>(
          value: _fontFamily,
          items: _fonts
              .map((f) => DropdownMenuItem(value: f, child: Text(f)))
              .toList(),
          onChanged: (v) => setState(() => _fontFamily = v!),
        ),
      ],
    );
  }

  Widget _buildSlider(
      String label, double value, double min, double max, Function(double) onChange) {
    return Row(
      children: [
        Text(label),
        Expanded(
          child: Slider(
            value: value,
            min: min,
            max: max,
            divisions: 30,
            label: value.toStringAsFixed(1),
            onChanged: onChange,
          ),
        ),
      ],
    );
  }

  Widget _buildAlignmentButtons() {
    return Row(
      children: [
        const Text('Alignment'),
        const SizedBox(width: 10),
        ToggleButtons(
          children: const [
            Icon(Icons.format_align_left),
            Icon(Icons.format_align_center),
            Icon(Icons.format_align_right),
            Icon(Icons.format_align_justify),
          ],
          isSelected: [
            _textAlign == TextAlign.left,
            _textAlign == TextAlign.center,
            _textAlign == TextAlign.right,
            _textAlign == TextAlign.justify,
          ],
          onPressed: (i) {
            setState(() {
              switch (i) {
                case 0:
                  _textAlign = TextAlign.left;
                  break;
                case 1:
                  _textAlign = TextAlign.center;
                  break;
                case 2:
                  _textAlign = TextAlign.right;
                  break;
                case 3:
                  _textAlign = TextAlign.justify;
                  break;
              }
            });
          },
        ),
      ],
    );
  }

  // --- UI Build ---
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Create Quote")),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  TextField(
                    controller: _textController,
                    decoration: const InputDecoration(
                        labelText: 'Quote', border: OutlineInputBorder()),
                    maxLines: 3,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _authorController,
                    decoration: const InputDecoration(
                        labelText: 'Author', border: OutlineInputBorder()),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 12),
                  Expanded(child: _buildPreview()),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      ElevatedButton.icon(
                          onPressed: _saveQuote,
                          icon: const Icon(Icons.save),
                          label: const Text('Save')),
                      ElevatedButton.icon(
                          onPressed: _shareQuote,
                          icon: const Icon(Icons.share),
                          label: const Text('Share')),
                    ],
                  ),
                ],
              ),
            ),
    );
  }
}



