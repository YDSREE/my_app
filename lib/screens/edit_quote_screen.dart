import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'choose_theme_screen.dart';

class EditQuoteScreenResult {
  final String quoteId;
  final String text;
  final String author;
  final Color bgColor;
  final String? bgImage;
  final Color fontColor;
  final double fontSize;
  final TextAlign alignment;
  final String fontFamily;
  final double letterSpacing;
  final double wordSpacing;

  EditQuoteScreenResult({
    required this.quoteId,
    required this.text,
    required this.author,
    required this.bgColor,
    this.bgImage,
    required this.fontColor,
    required this.fontSize,
    required this.alignment,
    required this.fontFamily,
    required this.letterSpacing,
    required this.wordSpacing,
  });
}

class EditQuoteScreen extends StatefulWidget {
  final String quoteId;
  final String text;
  final String author;
  final Color bgColor;
  final String? bgImage;
  final Color? fontColor;
  final double? fontSize;
  final TextAlign? alignment;
  final String? fontFamily;
  final double? letterSpacing;
  final double? wordSpacing;

  const EditQuoteScreen({
    super.key,
    required this.quoteId,
    required this.text,
    required this.author,
    required this.bgColor,
    this.bgImage,
    this.fontColor,
    this.fontSize,
    this.alignment,
    this.fontFamily,
    this.letterSpacing,
    this.wordSpacing,
  });

  @override
  State<EditQuoteScreen> createState() => _EditQuoteScreenState();
}

class _EditQuoteScreenState extends State<EditQuoteScreen> {
  late TextEditingController _textController;
  late TextEditingController _authorController;
  late Color _bgColor;
  String? _bgImage;
  late Color _fontColor;
  late double _fontSize;
  late TextAlign _alignment;
  late String _fontFamily;
  late double _letterSpacing;
  late double _wordSpacing;
  bool _isSaving = false;

  final List<Color> _presetColors = [
    Colors.white,
    Colors.black,
    Colors.teal,
    Colors.orangeAccent,
    Colors.deepPurple,
  ];

  final List<Color> _fontColors = [
    Colors.black,
    Colors.white,
    Colors.red,
    Colors.blue,
    Colors.green,
    Colors.purple,
    Colors.orange,
  ];

  final List<String> _fonts = [
    'Roboto',
    'Lobster',
    'Pacifico',
    'PlayfairDisplay',
    'Montserrat',
  ];

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.text);
    _authorController = TextEditingController(text: widget.author);
    _bgColor = widget.bgColor;
    _bgImage = widget.bgImage;
    _fontColor = widget.fontColor ?? Colors.white;
    _fontSize = widget.fontSize ?? 22.0;
    _alignment = widget.alignment ?? TextAlign.center;
    _fontFamily = widget.fontFamily ?? 'Roboto';
    _letterSpacing = widget.letterSpacing ?? 0.0;
    _wordSpacing = widget.wordSpacing ?? 0.0;
  }

  Future<String?> _uploadImage(File file) async {
    try {
      final ref = FirebaseStorage.instance
          .ref()
          .child('quote_backgrounds/${DateTime.now().millisecondsSinceEpoch}.jpg');
      final uploadTask = await ref.putFile(file);
      return await uploadTask.ref.getDownloadURL();
    } catch (e) {
      Fluttertoast.showToast(msg: 'Image upload failed: $e');
      return null;
    }
  }

  Future<void> _chooseBackground() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ChooseThemeScreen()),
    );

    if (!mounted || result == null) return;

    if (result is String) {
      if (!result.startsWith('assets/')) {
        final url = await _uploadImage(File(result));
        if (url != null) setState(() => _bgImage = url);
      } else {
        setState(() => _bgImage = result);
      }
    } else if (result is Map<String, dynamic>) {
      setState(() {
        _bgImage = result['bgImage'] ?? _bgImage;
        _bgColor = result['bgColor'] ?? _bgColor;
      });
    }
  }

  Future<void> _saveAndClose() async {
    final updatedText = _textController.text.trim();
    final updatedAuthor = _authorController.text.trim();

    if (updatedText.isEmpty) {
      Fluttertoast.showToast(msg: 'Please enter quote text');
      return;
    }

    setState(() => _isSaving = true);

    try {
      final docRef =
          FirebaseFirestore.instance.collection('quotes').doc(widget.quoteId);

      await docRef.update({
        'text': updatedText,
        'author': updatedAuthor.isEmpty ? 'Unknown' : updatedAuthor,
        'backgroundColor': _bgColor.value,
        'backgroundImage': _bgImage,
        'textColor': _fontColor.value,
        'fontSize': _fontSize,
        'alignment': _alignment.toString(),
        'fontFamily': _fontFamily,
        'letterSpacing': _letterSpacing,
        'wordSpacing': _wordSpacing,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Fluttertoast.showToast(msg: 'Quote updated successfully!');

      final result = EditQuoteScreenResult(
        quoteId: widget.quoteId,
        text: updatedText,
        author: updatedAuthor.isEmpty ? 'Unknown' : updatedAuthor,
        bgColor: _bgColor,
        bgImage: _bgImage,
        fontColor: _fontColor,
        fontSize: _fontSize,
        alignment: _alignment,
        fontFamily: _fontFamily,
        letterSpacing: _letterSpacing,
        wordSpacing: _wordSpacing,
      );

      Navigator.of(context).pop(result);
    } catch (e) {
      Fluttertoast.showToast(msg: 'Update failed: $e');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Widget _colorTile(Color c, {required bool isFont}) {
    final bool isSelected =
        isFont ? _fontColor.value == c.value : (_bgImage == null && _bgColor.value == c.value);
    return GestureDetector(
      onTap: () => setState(() {
        if (isFont) {
          _fontColor = c;
        } else {
          _bgColor = c;
          _bgImage = null;
        }
      }),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 6),
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: c,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.black12),
        ),
        child: isSelected
            ? Icon(Icons.check,
                color: c.computeLuminance() < 0.5 ? Colors.white : Colors.black)
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Quote'),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : _saveAndClose,
            child: _isSaving
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text('Save', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ✅ Preview
            Container(
              width: double.infinity,
              height: 220,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _bgColor,
                image: _bgImage != null
                    ? DecorationImage(
                        image: _bgImage!.startsWith('assets/')
                            ? AssetImage(_bgImage!) as ImageProvider
                            : NetworkImage(_bgImage!) as ImageProvider,
                        fit: BoxFit.cover,
                      )
                    : null,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Align(
                alignment: _alignment == TextAlign.left
                    ? Alignment.centerLeft
                    : _alignment == TextAlign.right
                        ? Alignment.centerRight
                        : Alignment.center,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _textController.text.isEmpty
                          ? 'Your quote preview...'
                          : _textController.text,
                      textAlign: _alignment,
                      style: TextStyle(
                        color: _fontColor,
                        fontSize: _fontSize,
                        fontFamily: _fontFamily,
                        letterSpacing: _letterSpacing,
                        wordSpacing: _wordSpacing,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (_authorController.text.isNotEmpty)
                      Text(
                        '- ${_authorController.text}',
                        textAlign: _alignment,
                        style: TextStyle(
                          color: _fontColor.withOpacity(0.8),
                          fontSize: _fontSize * 0.8,
                          fontFamily: _fontFamily,
                        ),
                      ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),
            TextField(
              controller: _textController,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Quote',
                border: OutlineInputBorder(),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _authorController,
              decoration: const InputDecoration(
                labelText: 'Author (optional)',
                border: OutlineInputBorder(),
              ),
              onChanged: (_) => setState(() {}),
            ),

            const SizedBox(height: 12),
            const Text('Font Settings', style: TextStyle(fontWeight: FontWeight.bold)),
            Row(
              children: [
                const Text('Font Size:'),
                Expanded(
                  child: Slider(
                    value: _fontSize,
                    min: 14,
                    max: 40,
                    divisions: 13,
                    label: _fontSize.round().toString(),
                    onChanged: (val) => setState(() => _fontSize = val),
                  ),
                ),
              ],
            ),

            const Text('Font Family:'),
            DropdownButton<String>(
              value: _fontFamily,
              items: _fonts.map((f) {
                return DropdownMenuItem(
                  value: f,
                  child: Text('Sample', style: TextStyle(fontFamily: f)),
                );
              }).toList(),
              onChanged: (val) => setState(() => _fontFamily = val!),
            ),

            const SizedBox(height: 8),
            const Text('Letter Spacing:'),
            Slider(
              value: _letterSpacing,
              min: 0,
              max: 10,
              divisions: 20,
              label: _letterSpacing.toStringAsFixed(1),
              onChanged: (v) => setState(() => _letterSpacing = v),
            ),

            const Text('Word Spacing:'),
            Slider(
              value: _wordSpacing,
              min: 0,
              max: 20,
              divisions: 20,
              label: _wordSpacing.toStringAsFixed(1),
              onChanged: (v) => setState(() => _wordSpacing = v),
            ),

            const SizedBox(height: 12),
            const Text('Font Color:'),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _fontColors.map((c) => _colorTile(c, isFont: true)).toList(),
              ),
            ),

            const SizedBox(height: 12),
            const Text('Text Alignment:'),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: Icon(Icons.format_align_left,
                      color: _alignment == TextAlign.left ? Colors.orange : Colors.grey),
                  onPressed: () => setState(() => _alignment = TextAlign.left),
                ),
                IconButton(
                  icon: Icon(Icons.format_align_center,
                      color: _alignment == TextAlign.center ? Colors.orange : Colors.grey),
                  onPressed: () => setState(() => _alignment = TextAlign.center),
                ),
                IconButton(
                  icon: Icon(Icons.format_align_right,
                      color: _alignment == TextAlign.right ? Colors.orange : Colors.grey),
                  onPressed: () => setState(() => _alignment = TextAlign.right),
                ),
              ],
            ),

            const SizedBox(height: 12),
            Row(
              children: [
                const Expanded(child: Text('Background')),
                ElevatedButton.icon(
                  onPressed: _chooseBackground,
                  icon: const Icon(Icons.image),
                  label: const Text('Choose Image'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _presetColors.map((c) => _colorTile(c, isFont: false)).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}



