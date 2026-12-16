import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:sigsure/services/auth_service.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart';

class UploadPage extends StatefulWidget {
  const UploadPage({super.key});

  @override
  State<UploadPage> createState() => _UploadPageState();
}

class _UploadPageState extends State<UploadPage> {
  File? _image1;
  File? _image2;
  final ImagePicker _picker = ImagePicker();
  String _predictionResult = "";
  bool _isLoading = false;

  // Define our color scheme
  final Color accentColor = Colors.teal;
  final Color secondaryColor = Colors.grey.shade200;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Check Signature"),
        centerTitle: true,
        backgroundColor: accentColor,
      ),
      body: Container(
        color: secondaryColor,
        child: Column(
          children: [
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      height: double.infinity,
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text("Image 1\n"),
                            Container(
                              padding: EdgeInsets.all(4.0),
                              width: 200,
                              height: 200,
                              color: accentColor.withOpacity(0.7),
                              child:
                                  _image1 != null
                                      ? Image.file(_image1!, fit: BoxFit.cover)
                                      : Icon(
                                        Icons.add,
                                        size: 50,
                                        color: secondaryColor,
                                      ),
                            ),
                            SizedBox(height: 10),
                            ElevatedButton(
                              onPressed: () {
                                pickImage(ImageSource.gallery, 1);
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: accentColor,
                                foregroundColor: secondaryColor,
                              ),
                              child: Text("Gallery"),
                            ),
                            SizedBox(height: 5),
                            ElevatedButton(
                              onPressed: () {
                                pickImage(ImageSource.camera, 1);
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: accentColor,
                                foregroundColor: secondaryColor,
                              ),
                              child: Text("Camera"),
                            ),
                            Text(
                              _image1 != null
                                  ? "\nImage Uploaded\n    successfully"
                                  : "\nPlease upload image\n",
                            ),
                          ],
                        ),
                      ),
                      color: secondaryColor,
                    ),
                  ),
                  Expanded(
                    child: Container(
                      height: double.infinity,
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text("Image 2\n"),
                            Container(
                              padding: EdgeInsets.all(4.0),
                              width: 200,
                              height: 200,
                              color: accentColor.withOpacity(0.7),
                              child:
                                  _image2 != null
                                      ? Image.file(_image2!, fit: BoxFit.cover)
                                      : Icon(
                                        Icons.add,
                                        size: 50,
                                        color: secondaryColor,
                                      ),
                            ),
                            SizedBox(height: 10),
                            ElevatedButton(
                              onPressed: () {
                                pickImage(ImageSource.gallery, 2);
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: accentColor,
                                foregroundColor: secondaryColor,
                              ),
                              child: Text("Gallery"),
                            ),
                            SizedBox(height: 5),
                            ElevatedButton(
                              onPressed: () {
                                pickImage(ImageSource.camera, 2);
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: accentColor,
                                foregroundColor: secondaryColor,
                              ),
                              child: Text("Camera"),
                            ),
                            Text(
                              _image2 != null
                                  ? "\nImage Uploaded\n    successfully"
                                  : "\nPlease upload image\n",
                            ),
                          ],
                        ),
                      ),
                      color: secondaryColor,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                color: accentColor,
                child: Text(
                  _predictionResult.isEmpty
                      ? "Prediction result will appear here"
                      : "Prediction: $_predictionResult",
                  style: TextStyle(
                    color: secondaryColor,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed:
                    (_image1 != null && _image2 != null && !_isLoading)
                        ? () => _checkSignature(context)
                        : null,
                child:
                    _isLoading
                        ? CircularProgressIndicator(color: secondaryColor)
                        : Text("Check Signature"),
                style: ElevatedButton.styleFrom(
                  backgroundColor: accentColor,
                  foregroundColor: secondaryColor,
                  padding: EdgeInsets.symmetric(vertical: 15),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> pickImage(ImageSource source, int imageNumber) async {
    try {
      final pickedFile = await _picker.pickImage(source: source);
      if (pickedFile != null) {
        setState(() {
          if (imageNumber == 1) {
            _image1 = File(pickedFile.path);
          } else {
            _image2 = File(pickedFile.path);
          }
        });
      }
    } catch (e) {
      print('Error picking image: $e');
    }
  }

  Future<void> _checkSignature(BuildContext context) async {
    if (_image1 == null || _image2 == null) {
      setState(() {
        _predictionResult = "Please upload both images";
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _predictionResult = "Processing...";
    });

    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('http://192.168.1.2:5001/verify'),
      );

      // Add the first image
      request.files.add(
        await http.MultipartFile.fromPath(
          'ref_signature',
          _image1!.path,
          filename: basename(_image1!.path),
        ),
      );

      // Add the second image
      request.files.add(
        await http.MultipartFile.fromPath(
          'test_signature',
          _image2!.path,
          filename: basename(_image2!.path),
        ),
      );

      // Send the request

      final AuthService authService = AuthService();
      request.headers['Authorization'] =
          'Bearer ${await authService.getToken()}';
      var response = await request.send();

      if (response.statusCode == 200) {
        // If the server returns a 200 OK response, parse the response
        var responseData = await response.stream.bytesToString();
        var decodedData = json.decode(responseData);

        setState(() {
          _predictionResult = decodedData['result'] ?? 'No result returned';
          _isLoading = false;
        });
      } else if (response.statusCode == 401) {
        // If the server returns a 401 Unauthorized response, navigate to login
        setState(() {
          _isLoading = false;
        });
        Navigator.of(context).pushReplacementNamed('/login');
      } else {
        setState(() {
          _predictionResult =
              'Failed to get prediction: Status ${response.statusCode}';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _predictionResult = 'Error: $e';
        _isLoading = false;
      });
    }
  }
}
