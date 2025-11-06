import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_fonts/google_fonts.dart';

class ChooseThemeScreen extends StatefulWidget {
  const ChooseThemeScreen({Key? key}) : super(key: key);

  @override
  State<ChooseThemeScreen> createState() => _ChooseThemeScreenState();
}

class _ChooseThemeScreenState extends State<ChooseThemeScreen> {
  int selectedIndex = -1;
  final ImagePicker _picker = ImagePicker();

  // List of default asset images
  final List<String> themeImages = [
    'assets/themes/back_img_2.jpg',
    'assets/themes/image6.jpeg',
    'assets/themes/back_quote_img.jpg',
    'assets/themes/images6.jpeg',
    'assets/themes/img_3.jpg',
    'assets/themes/img_4.jpg',
    'assets/themes/img_5.jpg',
  ];

  // Add picked images to this list
  final List<String> pickedImages = [];

  bool _isAsset(String path) => path.startsWith('assets/');

  Future<void> _pickFromDevice() async {
    final XFile? picked = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 2000,
      maxHeight: 2000,
      imageQuality: 85,
    );
    if (picked == null) return;

    setState(() {
      pickedImages.insert(0, picked.path);
      selectedIndex = 0; // auto-select the picked image
    });
  }

  ImageProvider _getImageProvider(String path) {
    return _isAsset(path) ? AssetImage(path) as ImageProvider : FileImage(File(path)) as ImageProvider;
  }

  @override
  Widget build(BuildContext context) {
    // Combine asset and picked images
    final allImages = [...pickedImages, ...themeImages];

    return Scaffold(
      backgroundColor: const Color(0xfffbe9d7),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          "Choose a theme you like",
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            fontSize: 20,
            color: Colors.black87,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _pickFromDevice,
            icon: const Icon(Icons.photo_library_outlined),
            tooltip: 'Pick from device',
            color: Colors.black87,
          ),
        ],
      ),
      body: Column(
        children: [
          const SizedBox(height: 10),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
              ),
              itemCount: allImages.length,
              itemBuilder: (context, index) {
                final path = allImages[index];
                final isSelected = selectedIndex == index;
                return GestureDetector(
                  onTap: () => setState(() => selectedIndex = index),
                  child: Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image(
                          image: _getImageProvider(path),
                          fit: BoxFit.cover,
                          width: double.infinity,
                          height: double.infinity,
                          errorBuilder: (context, error, stackTrace) => Container(
                            color: Colors.grey.shade200,
                            child: const Center(child: Icon(Icons.broken_image)),
                          ),
                        ),
                      ),
                      if (isSelected)
                        Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.white, width: 3),
                            color: Colors.black.withOpacity(0.3),
                          ),
                          child: const Center(
                            child: Icon(Icons.check_circle, color: Colors.white, size: 32),
                          ),
                        ),
                      Positioned(
                        left: 6,
                        top: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _isAsset(path) ? 'Asset' : 'Local',
                            style: const TextStyle(color: Colors.white, fontSize: 10),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          ElevatedButton(
            onPressed: selectedIndex == -1
                ? null
                : () => Navigator.pop(context, allImages[selectedIndex]),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orangeAccent,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 40, vertical: 12),
              child: Text("Continue"),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _pickFromDevice,
        child: const Icon(Icons.add_a_photo),
        tooltip: 'Pick from device',
      ),
    );
  }
}