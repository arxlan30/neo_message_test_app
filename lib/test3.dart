// import 'dart:io';
//
// import 'package:flutter/material.dart';
// import 'package:image_picker/image_picker.dart';
// import 'package:video_player/video_player.dart';
//
//
//
// import 'package:flutter/material.dart';
// import 'package:file_picker/file_picker.dart';
// import 'package:just_audio/just_audio.dart';
//
//
// class MyApp32 extends StatelessWidget {
//   @override
//   Widget build(BuildContext context) {
//     return MaterialApp(
//       title: 'Local Audio Player',
//       theme: ThemeData(primarySwatch: Colors.blue),
//       home: VideoPickerScreen(),
//     );
//   }
// }
//
// // class AudioPlayerScreen extends StatefulWidget {
// //   @override
// //   _AudioPlayerScreenState createState() => _AudioPlayerScreenState();
// // }
// //
// // class _AudioPlayerScreenState extends State<AudioPlayerScreen> {
// //   final AudioPlayer _player = AudioPlayer();
// //   double _volume = 1.0;
// //
// //   @override
// //   void dispose() {
// //     _player.dispose();
// //     super.dispose();
// //   }
// //
// //   Future<void> _pickAndPlayAudio() async {
// //     FilePickerResult? result = await FilePicker.platform.pickFiles(type: FileType.audio);
// //     if (result != null && result.files.single.path != null) {
// //       String path = result.files.single.path!;
// //       await _player.setFilePath(path);
// //       _player.play();
// //     }
// //   }
// //
// //   void _changeVolume(double value) {
// //     setState(() {
// //       _volume = value;
// //       _player.setVolume(_volume);
// //     });
// //   }
// //
// //   @override
// //   Widget build(BuildContext context) {
// //     return Scaffold(
// //       appBar: AppBar(title: Text('Local Audio Player')),
// //       body: Padding(
// //         padding: const EdgeInsets.all(20.0),
// //         child: Column(
// //           children: [
// //             ElevatedButton(
// //               onPressed: _pickAndPlayAudio,
// //               child: Text('Pick and Play Audio'),
// //             ),
// //             SizedBox(height: 40),
// //             Text('Volume', style: TextStyle(fontSize: 18)),
// //             Slider(
// //               min: 0,
// //               max: 1,
// //               value: _volume,
// //               onChanged: _changeVolume,
// //             ),
// //             StreamBuilder<PlayerState>(
// //               stream: _player.playerStateStream,
// //               builder: (context, snapshot) {
// //                 final playerState = snapshot.data;
// //                 final isPlaying = playerState?.playing ?? false;
// //                 return IconButton(
// //                   iconSize: 64,
// //                   icon: Icon(isPlaying ? Icons.pause_circle : Icons.play_circle),
// //                   onPressed: () {
// //                     isPlaying ? _player.pause() : _player.play();
// //                   },
// //                 );
// //               },
// //             ),
// //           ],
// //         ),
// //       ),
// //     );
// //   }
// // }
//
//
// class VideoPickerScreen extends StatefulWidget {
//   const VideoPickerScreen({super.key});
//
//   @override
//   State<VideoPickerScreen> createState() => _VideoPickerScreenState();
// }
//
// class _VideoPickerScreenState extends State<VideoPickerScreen> {
//   VideoPlayerController? _controller;
//   final ImagePicker _picker = ImagePicker();
//   XFile? _videoFile;
//
//   @override
//   void dispose() {
//     _controller?.dispose();
//     super.dispose();
//   }
//
//   Future<void> _pickVideo() async {
//     print("object=======================?");
//     _controller?.dispose();
//     _controller = VideoPlayerController.asset("assets/video.mp4")
//       ..initialize().then((_) {
//         setState(() {});
//       });
//     _controller?.play();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return GestureDetector(
//       onTap: (){
//         print("object=======================>");
//         _controller?.dispose();
//         _controller = VideoPlayerController.asset("assets/video.mp4")
//           ..initialize().then((_) {
//             setState(() {});
//           });
//         _controller?.play();
//       },
//       child: Scaffold(
//         appBar: AppBar(
//           title: const Text('Pick & Play Video'),
//         ),
//         body: Center(
//           child: _controller != null && _controller!.value.isInitialized
//               ? AspectRatio(
//             aspectRatio: _controller!.value.aspectRatio,
//             child: VideoPlayer(_controller!),
//           )
//               : const Text('No video selected'),
//         ),
//         floatingActionButton: FloatingActionButton(
//           onPressed: _pickVideo,
//           child: const Icon(Icons.video_library),
//         ),
//       ),
//     );
//   }
// }
