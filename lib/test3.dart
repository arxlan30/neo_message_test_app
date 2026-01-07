// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
//
//
// class MyApp22 extends StatelessWidget {
//   const MyApp({Key? key}) : super(key: key);
//
//   @override
//   Widget build(BuildContext context) {
//     return MaterialApp(
//       title: 'USB Tethering Control',
//       theme: ThemeData(
//         primarySwatch: Colors.blue,
//       ),
//       home: const TetheringPage(),
//     );
//   }
// }
//
// class TetheringPage extends StatefulWidget {
//   const TetheringPage({Key? key}) : super(key: key);
//
//   @override
//   State<TetheringPage> createState() => _TetheringPageState();
// }
//
// class _TetheringPageState extends State<TetheringPage> {
//   static const platform = MethodChannel('com.example.app/tethering');
//
//   String _statusMessage = 'Checking USB connection...';
//   bool _isUsbConnected = false;
//   bool _isTetheringEnabled = false;
//   bool _isLoading = false;
//
//   @override
//   void initState() {
//     super.initState();
//     _checkUsbConnection();
//   }
//
//   Future<void> _checkUsbConnection() async {
//     try {
//       final bool isConnected =
//           await platform.invokeMethod<bool>('checkUsbConnection') ?? false;
//       setState(() {
//         _isUsbConnected = isConnected;
//         _statusMessage = isConnected
//             ? 'USB connected and ready'
//             : 'USB not connected';
//       });
//     } catch (e) {
//       setState(() {
//         _statusMessage = 'Error checking USB: $e';
//       });
//     }
//   }
//
//   Future<void> _checkTetheringStatus() async {
//     try {
//       final bool isEnabled =
//           await platform.invokeMethod<bool>('isTetheringEnabled') ?? false;
//       setState(() {
//         _isTetheringEnabled = isEnabled;
//       });
//     } catch (e) {
//       print('Error checking tethering: $e');
//     }
//   }
//
//   Future<void> _enableUsbTethering() async {
//     if (!_isUsbConnected) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text('USB not connected')),
//       );
//       return;
//     }
//
//     setState(() {
//       _isLoading = true;
//     });
//
//     try {
//       final bool success =
//           await platform.invokeMethod<bool>('enableUsbTethering') ?? false;
//       setState(() {
//         _statusMessage =
//         success ? 'USB tethering enabled' : 'Failed to enable tethering';
//         _isTetheringEnabled = success;
//       });
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text(_statusMessage),
//           backgroundColor: success ? Colors.green : Colors.red,
//         ),
//       );
//     } catch (e) {
//       setState(() {
//         _statusMessage = 'Error: $e';
//       });
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text('Error: $e'),
//           backgroundColor: Colors.red,
//         ),
//       );
//     } finally {
//       setState(() {
//         _isLoading = false;
//       });
//     }
//   }
//
//   Future<void> _disableUsbTethering() async {
//     setState(() {
//       _isLoading = true;
//     });
//
//     try {
//       final bool success =
//           await platform.invokeMethod<bool>('disableUsbTethering') ?? false;
//       setState(() {
//         _statusMessage =
//         success ? 'USB tethering disabled' : 'Failed to disable tethering';
//         _isTetheringEnabled = !success;
//       });
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text(_statusMessage),
//           backgroundColor: success ? Colors.green : Colors.red,
//         ),
//       );
//     } catch (e) {
//       setState(() {
//         _statusMessage = 'Error: $e';
//       });
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text('Error: $e'),
//           backgroundColor: Colors.red,
//         ),
//       );
//     } finally {
//       setState(() {
//         _isLoading = false;
//       });
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text('USB Tethering Control'),
//       ),
//       body: Padding(
//         padding: const EdgeInsets.all(16.0),
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Container(
//               padding: const EdgeInsets.all(16),
//               decoration: BoxDecoration(
//                 color: Colors.grey[200],
//                 borderRadius: BorderRadius.circular(8),
//               ),
//               child: Column(
//                 children: [
//                   Text(
//                     _statusMessage,
//                     style: const TextStyle(
//                       fontSize: 18,
//                       fontWeight: FontWeight.bold,
//                     ),
//                     textAlign: TextAlign.center,
//                   ),
//                   const SizedBox(height: 12),
//                   Text(
//                     'USB Connected: ${_isUsbConnected ? "Yes" : "No"}',
//                     style: TextStyle(
//                       fontSize: 16,
//                       color: _isUsbConnected ? Colors.green : Colors.red,
//                     ),
//                   ),
//                   const SizedBox(height: 8),
//                   Text(
//                     'Tethering Enabled: ${_isTetheringEnabled ? "Yes" : "No"}',
//                     style: TextStyle(
//                       fontSize: 16,
//                       color: _isTetheringEnabled ? Colors.green : Colors.red,
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//             const SizedBox(height: 32),
//             ElevatedButton.icon(
//               onPressed: _isLoading ? null : _checkUsbConnection,
//               icon: const Icon(Icons.refresh),
//               label: const Text('Check USB Connection'),
//               style: ElevatedButton.styleFrom(
//                 padding: const EdgeInsets.symmetric(
//                   horizontal: 24,
//                   vertical: 12,
//                 ),
//               ),
//             ),
//             const SizedBox(height: 16),
//             ElevatedButton.icon(
//               onPressed: _isLoading ? null : _enableUsbTethering,
//               icon: const Icon(Icons.router),
//               label: const Text('Enable USB Tethering'),
//               style: ElevatedButton.styleFrom(
//                 backgroundColor: Colors.green,
//                 padding: const EdgeInsets.symmetric(
//                   horizontal: 24,
//                   vertical: 12,
//                 ),
//               ),
//             ),
//             const SizedBox(height: 16),
//             ElevatedButton.icon(
//               onPressed: _isLoading ? null : _disableUsbTethering,
//               icon: const Icon(Icons.router_off),
//               label: const Text('Disable USB Tethering'),
//               style: ElevatedButton.styleFrom(
//                 backgroundColor: Colors.red,
//                 padding: const EdgeInsets.symmetric(
//                   horizontal: 24,
//                   vertical: 12,
//                 ),
//               ),
//             ),
//             if (_isLoading)
//               const Padding(
//                 padding: EdgeInsets.only(top: 32),
//                 child: CircularProgressIndicator(),
//               ),
//           ],
//         ),
//       ),
//     );
//   }
// }