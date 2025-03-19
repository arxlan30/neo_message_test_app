import 'dart:io';
import 'dart:typed_data';
import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:path_provider/path_provider.dart';

Future<String> encryptFile(File file, String key) async {
  final keyBytes = encrypt.Key.fromUtf8(key.padRight(32, ' ')); // AES-256 key
  final iv = encrypt.IV.fromLength(16); // Random IV (MUST be saved for decryption)

  final encrypter = encrypt.Encrypter(encrypt.AES(keyBytes, mode: encrypt.AESMode.cbc));

  // Read the file as bytes
  Uint8List fileBytes = await file.readAsBytes();

  // Encrypt the file bytes
  final encryptedBytes = encrypter.encryptBytes(fileBytes, iv: iv).bytes;

  // Combine IV and encrypted data (IV is needed for decryption)
  final encryptedData = iv.bytes + encryptedBytes;

  // Save the encrypted file
  final directory = await getApplicationDocumentsDirectory();
  final encryptedFile = File('${directory.path}/encrypted_file.enc');
  await encryptedFile.writeAsBytes(encryptedData);

  print("File encrypted successfully: ${encryptedFile.path}");
  return encryptedFile.path;
}


Future<String> decryptFile(File encryptedFile, String key) async {
  final keyBytes = encrypt.Key.fromUtf8(key.padRight(32, ' '));

  // Read the encrypted file as bytes
  Uint8List encryptedData = await encryptedFile.readAsBytes();

  // Extract IV from the beginning of the encrypted file
  final iv = encrypt.IV(Uint8List.fromList(encryptedData.sublist(0, 16))); // Extracted IV

  // Extract encrypted bytes (excluding IV)
  final encryptedBytes = encryptedData.sublist(16);

  final encrypter = encrypt.Encrypter(encrypt.AES(keyBytes, mode: encrypt.AESMode.cbc));

  // Decrypt the file bytes
  final decryptedBytes = encrypter.decryptBytes(encrypt.Encrypted(encryptedBytes), iv: iv);

  // Save the decrypted file (ensure correct file extension)
  final directory = await getApplicationDocumentsDirectory();
  final decryptedFile = File('${directory.path}/decrypted_file.jpg'); // Ensure correct extension
  await decryptedFile.writeAsBytes(decryptedBytes);

  print("File decrypted successfully: ${decryptedFile.path}");
  return decryptedFile.path;
}
