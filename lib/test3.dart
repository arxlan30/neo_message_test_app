import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_file_dialog/flutter_file_dialog.dart';
import 'package:permission_handler/permission_handler.dart';

class SdCardSafExample extends StatefulWidget {
  @override
  State<SdCardSafExample> createState() => _SdCardSafExampleState();
}

class _SdCardSafExampleState extends State<SdCardSafExample> {
  String message = "No action yet";
  String folderPathLink = "";

  Future<void> _writeToSdCard() async {
    // Request permissions
    if (!await Permission.manageExternalStorage.request().isGranted) {
      setState(() => message = "Permission denied");
      return;
    }

    // Ask user to pick a folder (preferably on SD card)
    final folderPath = await FilePicker.platform.getDirectoryPath(
      dialogTitle: "Choose a folder on your SD card",
    );

    if (folderPath == null) {
      setState(() => message = "No folder selected");
      return;
    }

    final file = File("$folderPath/flutter_test_file.txt");
print("$folderPath/flutter_test_file.txt");
    setState(() {
      folderPathLink = '$folderPath/flutter_test_file.txt';

    });
    try {
      await file.writeAsString("Hello from Flutter! This file is saved via SAF.");
      setState(() => message = "File written at:\n${file.path}");
    } catch (e) {
      setState(() => message = "Write error: $e");
    }
  }

  Future<void> _readFromSdCard() async {
    // final fileResult = await FilePicker.platform.pickFiles(
    //   dialogTitle: "Pick the text file to read",
    //   type: FileType.custom,
    //   allowedExtensions: ['txt'],
    // );
    //
    // if (fileResult == null || fileResult.files.isEmpty) {
    //   setState(() => message = "No file selected");
    //   return;
    // }

    var filePath = folderPathLink;
    final file = File(filePath);

    try {
      final text = await file.readAsString();
      setState(() => message = "Read from:\n$filePath\n\nContent:\n$text");
    } catch (e) {
      setState(() => message = "Read error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("SD Card SAF Example")),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            ElevatedButton(
              onPressed: _writeToSdCard,
              child: const Text("Write text to SD Card"),
            ),
            ElevatedButton(
              onPressed: _readFromSdCard,
              child: const Text("Read text from SD Card"),
            ),
            SizedBox(height: 20),
            Expanded(
              child: SingleChildScrollView(
                child: Text(message),
              ),
            ),
          ],
        ),
      ),
    );
  }
}











// import 'package:file_picker/file_picker.dart';
// import 'package:flutter/material.dart';
// import 'package:video_player/video_player.dart';
// import 'package:battery_plus/battery_plus.dart';
// import 'package:wakelock_plus/wakelock_plus.dart';
// import 'package:hive/hive.dart';
// import 'package:hive_flutter/hive_flutter.dart';
// import 'package:image_picker/image_picker.dart';
// import 'dart:async';
// import 'dart:io';
//
// class VideoBatteryTracker extends StatefulWidget {
//   @override
//   _VideoBatteryTrackerState createState() => _VideoBatteryTrackerState();
// }
//
// class _VideoBatteryTrackerState extends State<VideoBatteryTracker> {
//   VideoPlayerController? _controller;
//   Battery _battery = Battery();
//   Box? _box;
//   Timer? _timer;
//   int _minutesPassed = 1;
//   List<Map<String, dynamic>> _currentSessionData = [];
//   File? _videoFile;
//   int _videoRepeats = 1;
//   String? _sessionKey;
//
//   @override
//   void initState() {
//     super.initState();
//     _box = Hive.box('batteryInfo');
//     WakelockPlus.enable(); // keep screen awake
//     _pickVideo();
//   }
//
//   /// Pick video using file picker
//   Future<void> _pickVideo() async {
//     FilePickerResult? result = await FilePicker.platform.pickFiles(
//       type: FileType.any,
//     );
//
//     if (result != null && result.files.single.path != null) {
//       _videoFile = File(result.files.single.path!);
//       _askRepeatCount();
//     }
//   }
//
//   /// Ask user how many times video should play in 1 hour
//   void _askRepeatCount() async {
//     TextEditingController _controllerInput = TextEditingController();
//
//     await showDialog(
//       context: context,
//       builder: (_) => AlertDialog(
//         title: Text('Enter number of times to play video in 1 hour'),
//         content: TextField(
//           controller: _controllerInput,
//           keyboardType: TextInputType.number,
//           decoration: InputDecoration(hintText: 'e.g. 7'),
//         ),
//         actions: [
//           TextButton(
//             onPressed: () {
//               if (_controllerInput.text.isNotEmpty) {
//                 _videoRepeats = int.parse(_controllerInput.text);
//                 Navigator.pop(context);
//                 _initializeVideo();
//                 _startBatteryTracking();
//               }
//             },
//             child: Text('OK'),
//           ),
//         ],
//       ),
//     );
//   }
//
//   /// Initialize video controller
//   void _initializeVideo() {
//     if (_videoFile == null) return;
//
//     _controller = VideoPlayerController.file(_videoFile!)
//       ..initialize().then((_) {
//         setState(() {});
//         _playVideoEvenly();
//       });
//   }
//
//   /// Play video evenly spaced in 1 hour
//   void _playVideoEvenly() async {
//     if (_controller == null) return;
//
//     double videoLengthSec = _controller!.value.duration.inSeconds.toDouble();
//     double totalHourSec = 60 * 60;
//     double gapSec = (totalHourSec - (videoLengthSec * _videoRepeats)) / _videoRepeats;
//
//     for (int i = 0; i < _videoRepeats; i++) {
//       _controller!.play();
//       await Future.delayed(Duration(seconds: videoLengthSec.toInt()));
//       _controller!.pause();
//       _controller!.seekTo(Duration.zero);
//
//       if (i != _videoRepeats - 1 && gapSec > 0) {
//         await Future.delayed(Duration(seconds: gapSec.toInt()));
//       }
//     }
//   }
//
//   /// Battery tracking every 1 minute
//   void _startBatteryTracking() {
//     _minutesPassed = 1;
//     _currentSessionData = [];
//     _sessionKey = 'session_${DateTime.now().millisecondsSinceEpoch}';
//
//     _timer = Timer.periodic(const Duration(minutes: 1), (timer) async {
//       if (_minutesPassed > 60) {
//         _stopTracking();
//         return;
//       }
//
//       int batteryLevel = await _battery.batteryLevel;
//       Map<String, dynamic> record = {
//         'timestamp': DateTime.now().toIso8601String(),
//         'minute': _minutesPassed,
//         'battery': batteryLevel,
//       };
//
//       _currentSessionData.add(record);
//       _box?.put(_sessionKey!, _currentSessionData);
//
//       setState(() {}); // update UI
//       _minutesPassed += 1;
//     });
//   }
//
//   /// Stop tracking and video
//   void _stopTracking() {
//     _controller?.pause();
//     _timer?.cancel();
//     WakelockPlus.disable();
//   }
//
//   /// Read all old stored Hive sessions
//   void _readOldData() {
//     showDialog(
//       context: context,
//       builder: (_) {
//         List<Widget> widgets = [];
//         _box?.toMap().forEach((key, value) {
//           widgets.add(Text('--- $key ---',
//               style: TextStyle(fontWeight: FontWeight.bold)));
//
//           if (value is List) {
//             for (var entry in value) {
//               if (entry is Map) {
//                 widgets.add(Text(
//                   'Minute ${entry['minute']}: '
//                       'Battery ${entry['battery']}% at ${entry['timestamp']}',
//                 ));
//               } else {
//                 widgets.add(Text(entry.toString())); // fallback
//               }
//             }
//           } else {
//             widgets.add(Text(value.toString())); // fallback
//           }
//
//         });
//
//         return AlertDialog(
//           title: Text('All Stored Sessions'),
//           content: SingleChildScrollView(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: widgets,
//             ),
//           ),
//           actions: [
//             TextButton(
//               onPressed: () => Navigator.pop(context),
//               child: Text('Close'),
//             ),
//           ],
//         );
//       },
//     );
//   }
//
//   @override
//   void dispose() {
//     _controller?.dispose();
//     _timer?.cancel();
//     WakelockPlus.disable();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(title: Text('Video Battery Tracker')),
//       body: Column(
//         children: [
//           _controller != null && _controller!.value.isInitialized
//               ? AspectRatio(
//             aspectRatio: _controller!.value.aspectRatio,
//             child: VideoPlayer(_controller!),
//           )
//               : Container(
//             height: 200,
//             child: Center(child: Text('Select a video first')),
//           ),
//           SizedBox(height: 20),
//           Expanded(
//             child: ListView.builder(
//               itemCount: _currentSessionData.length,
//               itemBuilder: (context, index) {
//                 final entry = _currentSessionData[index];
//                 return ListTile(
//                   title: Text('Minute ${entry['minute']}: Battery ${entry['battery']}%'),
//                   subtitle: Text(entry['timestamp']),
//                 );
//               },
//             ),
//           ),
//         ],
//       ),
//       floatingActionButton: FloatingActionButton(
//         onPressed: _readOldData,
//         child: Icon(Icons.history),
//       ),
//     );
//   }
// }