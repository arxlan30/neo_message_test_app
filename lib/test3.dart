import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/services.dart';

class IPAddressInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditingValue(
      TextEditingValue oldValue,
      TextEditingValue newValue,
      ) {
    String text = newValue.text.replaceAll('.', ''); // Remove dots

    // Only allow digits
    if (text.isEmpty) {
      return newValue.copyWith(text: '');
    }

    // Limit to 12 digits max (for 255.255.255.255)
    if (text.length > 12) {
      text = text.substring(0, 12);
    }

    String formatted = _formatIP(text);

    // Calculate new cursor position
    int cursorPos = _calculateCursorPosition(
      oldValue.text,
      formatted,
      newValue.selection.baseOffset,
    );

    return newValue.copyWith(
      text: formatted,
      selection: TextSelection.collapsed(offset: cursorPos),
    );
  }

  String _formatIP(String digits) {
    if (digits.isEmpty) return '';

    List<String> octets = [];
    int index = 0;

    // Process first three octets with validation
    for (int i = 0; i < 3 && index < digits.length; i++) {
      String octet = '';

      // Each octet can be 1-3 digits, max value 255
      for (int j = 0; j < 3 && index < digits.length; j++) {
        String temp = octet + digits[index];
        int value = int.parse(temp);

        if (value <= 255) {
          octet = temp;
          index++;
        } else {
          break;
        }
      }

      if (octet.isNotEmpty) {
        octets.add(octet);
      }
    }

    // Add remaining digits to the last octet (if less than 3 octets)
    if (octets.length < 4 && index < digits.length) {
      String lastOctet = octets.isNotEmpty ? octets.removeLast() : '';
      String temp = lastOctet + digits.substring(index);

      // Keep adding digits until we exceed 255 or reach 3 digits
      for (int i = lastOctet.length; i < temp.length; i++) {
        int value = int.parse(temp.substring(0, i + 1));
        if (value <= 255) {
          lastOctet = temp.substring(0, i + 1);
        } else {
          break;
        }
      }

      if (lastOctet.isNotEmpty) {
        octets.add(lastOctet);
      }
    }

    return octets.join('.');
  }

  int _calculateCursorPosition(
      String oldText,
      String newText,
      int oldCursorPos,
      ) {
    // Simple cursor position calculation
    if (newText.length >= oldText.length) {
      return newText.length;
    }
    return oldCursorPos;
  }

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    // TODO: implement formatEditUpdate
    throw UnimplementedError();
  }
}

// Example Usage in a StatefulWidget
class IPAddressInput extends StatefulWidget {
  @override
  State<IPAddressInput> createState() => _IPAddressInputState();
}

class _IPAddressInputState extends State<IPAddressInput> {
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _isValidIP(String ip) {
    final pattern = RegExp(r'^(\d{1,3}\.){3}\d{1,3}$');
    if (!pattern.hasMatch(ip)) return false;

    final parts = ip.split('.');
    return parts.every((part) => int.parse(part) <= 255);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('IP Address Input')),
      body: Padding(
        padding: EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _controller,
              inputFormatters: [IPAddressInputFormatter()],
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Enter IP Address',
                hintText: '192.168.1.1',
                border: OutlineInputBorder(),
                suffixIcon: _controller.text.isNotEmpty
                    ? Icon(
                  _isValidIP(_controller.text)
                      ? Icons.check_circle
                      : Icons.info,
                  color: _isValidIP(_controller.text)
                      ? Colors.green
                      : Colors.orange,
                )
                    : null,
              ),
              onChanged: (value) {
                setState(() {});
              },
            ),
            SizedBox(height: 20),
            Text(
              'Current Input: ${_controller.text}',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            if (_controller.text.isNotEmpty)
              Text(
                'Valid IP: ${_isValidIP(_controller.text) ? "✓ Yes" : "✗ No"}',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: _isValidIP(_controller.text) ? Colors.green : Colors.red,
                ),
              ),
          ],
        ),
      ),
    );
  }
}