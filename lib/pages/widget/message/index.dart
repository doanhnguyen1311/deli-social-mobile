// import 'package:flutter/material.dart';

// class MessageWidget extends StatelessWidget {
//   Widget _buildTypingIndicator() {
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 8),
//       child: Row(
//         children: [
//           Container(
//             padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
//             decoration: BoxDecoration(
//               color: Colors.grey.shade800,
//               borderRadius: BorderRadius.circular(18),
//             ),
//             child: Text(
//               '${widget.userName.split(' ').last} đang nhập...',
//               style: TextStyle(color: Colors.grey.shade400, fontSize: 13),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildImagePreview() {
//     return Container(
//       padding: const EdgeInsets.all(12),
//       decoration: BoxDecoration(
//         color: const Color(0xFF2A1F3D),
//         border: Border(top: BorderSide(color: Colors.white.withOpacity(0.1))),
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           SizedBox(
//             height: 80,
//             child: ListView.builder(
//               scrollDirection: Axis.horizontal,
//               itemCount: _selectedImages.length,
//               itemBuilder: (context, index) {
//                 return Stack(
//                   children: [
//                     Container(
//                       margin: const EdgeInsets.only(right: 8),
//                       width: 80,
//                       height: 80,
//                       decoration: BoxDecoration(
//                         borderRadius: BorderRadius.circular(8),
//                         image: DecorationImage(
//                           image: FileImage(_selectedImages[index]),
//                           fit: BoxFit.cover,
//                         ),
//                       ),
//                     ),
//                     Positioned(
//                       top: 4,
//                       right: 12,
//                       child: GestureDetector(
//                         onTap: () => _removeImage(index),
//                         child: Container(
//                           padding: const EdgeInsets.all(4),
//                           decoration: BoxDecoration(
//                             color: Colors.black.withOpacity(0.6),
//                             shape: BoxShape.circle,
//                           ),
//                           child: const Icon(
//                             Icons.close,
//                             color: Colors.white,
//                             size: 16,
//                           ),
//                         ),
//                       ),
//                     ),
//                   ],
//                 );
//               },
//             ),
//           ),
//           const SizedBox(height: 8),
//           Text(
//             '${_selectedImages.length} ảnh đã chọn',
//             style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildInputArea() {
//     return Container(
//       padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
//       decoration: BoxDecoration(
//         color: const Color(0xFF2A1F3D),
//         border: Border(top: BorderSide(color: Colors.white.withOpacity(0.1))),
//       ),
//       child: Row(
//         children: [
//           // Nút chọn ảnh
//           IconButton(
//             onPressed: _isSending ? null : _pickImages,
//             icon: const Icon(Icons.image),
//             color: Colors.pinkAccent,
//           ),

//           // Input field
//           Expanded(
//             child: TextField(
//               controller: _messageController,
//               enabled: !_isSending,
//               style: const TextStyle(color: Colors.white),
//               decoration: InputDecoration(
//                 hintText: 'Aa',
//                 hintStyle: TextStyle(color: Colors.grey.shade600),
//                 filled: true,
//                 fillColor: const Color(0xFF1A1625),
//                 border: OutlineInputBorder(
//                   borderRadius: BorderRadius.circular(24),
//                   borderSide: BorderSide.none,
//                 ),
//                 contentPadding: const EdgeInsets.symmetric(
//                   horizontal: 16,
//                   vertical: 10,
//                 ),
//               ),
//               onChanged: (value) {
//                 _onTyping(value.isNotEmpty);
//               },
//               onSubmitted: (_) => _sendMessage(),
//             ),
//           ),

//           // Nút gửi
//           IconButton(
//             onPressed: _isSending ? null : _sendMessage,
//             icon: _isSending
//                 ? const SizedBox(
//                     width: 20,
//                     height: 20,
//                     child: CircularProgressIndicator(
//                       strokeWidth: 2,
//                       color: Colors.pinkAccent,
//                     ),
//                   )
//                 : const Icon(Icons.send),
//             color: Colors.pinkAccent,
//           ),
//         ],
//       ),
//     );
//   }
// }