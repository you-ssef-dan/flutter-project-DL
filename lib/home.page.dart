import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  File? _image;
  String _result = "Select an image to classify";

  // TFLite Variables
  Interpreter? _interpreter;
  List<String> _labels = [];
  final picker = ImagePicker();

  // --- CRITICAL SETTINGS FOR YOUR MODEL ---
  // Your Python code: img_height, img_width = 32, 32
  static const int inputSize = 32;

  static const String modelPath = "assets/models/model.tflite";
  static const String labelsPath = "assets/models/labels.txt";

  @override
  void initState() {
    super.initState();
    _loadModel();
  }

  @override
  void dispose() {
    _interpreter?.close();
    super.dispose();
  }

  Future<void> _loadModel() async {
    try {
      _interpreter = await Interpreter.fromAsset(modelPath);

      // Load labels
      final labelData = await rootBundle.loadString(labelsPath);
      setState(() {
        _labels = labelData.split('\n');
      });
      print("Model loaded successfully");
    } catch (e) {
      print("Error loading model: $e");
    }
  }

  // UPDATED: Now accepts the source (Camera or Gallery)
  Future<void> _pickImage(ImageSource source) async {
    final pickedFile = await picker.pickImage(source: source);
    if (pickedFile != null) {
      setState(() {
        _image = File(pickedFile.path);
        _result = "Predicting...";
      });
      await _runInference(_image!);
    }
  }

  Future<void> _runInference(File imageFile) async {
    if (_interpreter == null) {
      setState(() => _result = "Model not loaded");
      return;
    }

    try {
      // 1. Decode the image
      final rawImage = img.decodeImage(imageFile.readAsBytesSync())!;

      // 2. Resize to 32x32 (Matches your training code)
      final resizedImage = img.copyResize(rawImage, width: inputSize, height: inputSize);

      // 3. Create Input Buffer (Float32 [1, 32, 32, 3])
      // NOTE: We send values 0.0 - 255.0 because your model's first layer is Rescaling(1/255)
      var input = List.generate(1, (i) =>
          List.generate(inputSize, (y) =>
              List.generate(inputSize, (x) {
                final pixel = resizedImage.getPixel(x, y);
                return [
                  pixel.r.toDouble(), // Red (0-255)
                  pixel.g.toDouble(), // Green (0-255)
                  pixel.b.toDouble()  // Blue (0-255)
                ];
              })
          )
      );

      // 4. Output Buffer
      var outputShape = _interpreter!.getOutputTensor(0).shape;
      var output = List.filled(outputShape[0] * outputShape[1], 0.0).reshape(outputShape);

      // 5. Run Inference
      _interpreter!.run(input, output);

      // 6. Parse Result
      List<double> probabilities = output[0] as List<double>;

      int maxIndex = 0;
      double maxConfidence = 0.0;
      for (int i = 0; i < probabilities.length; i++) {
        if (probabilities[i] > maxConfidence) {
          maxConfidence = probabilities[i];
          maxIndex = i;
        }
      }

      String labelName = _labels.isNotEmpty && maxIndex < _labels.length
          ? _labels[maxIndex]
          : "Class $maxIndex";

      setState(() {
        _result = "$labelName\nConfidence: ${(maxConfidence * 100).toStringAsFixed(1)}%";
      });

    } catch (e) {
      print("Error running model: $e");
      setState(() => _result = "Error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Fruit Classifier")),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _image != null
                ? Image.file(_image!, height: 250, width: 250, fit: BoxFit.contain)
                : Container(
                height: 250,
                width: 250,
                color: Colors.grey[200],
                child: const Icon(Icons.image, size: 50)
            ),
            const SizedBox(height: 30),

            // UPDATED: Buttons Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // Camera Button
                ElevatedButton.icon(
                  onPressed: () => _pickImage(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt),
                  label: const Text("Camera"),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                  ),
                ),

                // Gallery Button
                ElevatedButton.icon(
                  onPressed: () => _pickImage(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library),
                  label: const Text("Gallery"),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),
            Text(
              _result,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}