// import 'package:deli_social_mobile/model/Friend/Friend.dart';
// import 'package:flutter/material.dart';

// class ListFriend extends StatefulWidget {
//   const ListFriend({Key? key}) : super(key: key);

//   @override
//   State<ListFriend> createState() => _ListFriendState();
// }

// class _ListFriendState extends State<ListFriend> {
//   List<Friend> friends = [
//     Friend("Huế", "https://cdn-media.sforum.vn/storage/app/media/anh-dep-16.jpg", "Nguyễn Văn Doanh", "abc"),
//     Friend("Huế", "https://cdn-media.sforum.vn/storage/app/media/anh-dep-16.jpg", "Phan Thị Anh Thư", "bcd"),
//     Friend("Đà Nẵng", "https://cdn-media.sforum.vn/storage/app/media/anh-dep-16.jpg", "Trần Minh Hoàng", "Hey, bạn khoẻ không?"),
//     Friend("Hà Nội", "https://cdn-media.sforum.vn/storage/app/media/anh-dep-16.jpg", "Lê Thị Ngọc", "Hẹn gặp cuối tuần nhé"),
//     Friend("TP. Hồ Chí Minh", "https://cdn-media.sforum.vn/storage/app/media/anh-dep-16.jpg", "Nguyễn Quốc Anh", "Đang làm gì đấy?"),
//     Friend("Cần Thơ", "https://cdn-media.sforum.vn/storage/app/media/anh-dep-16.jpg", "Võ Thanh Tùng", "Mai cà phê không?"),
//     Friend("Huế", "https://cdn-media.sforum.vn/storage/app/media/anh-dep-16.jpg", "Đặng Thùy Linh", "Ok nha 👍"),
//     Friend("Hải Phòng", "https://cdn-media.sforum.vn/storage/app/media/anh-dep-16.jpg", "Phạm Đức Long", "Tối nay rảnh không?"),
//   ];

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.transparent,
//       body: ListView.builder(
//         padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
//         itemCount: friends.length,
//         itemBuilder: (context, index) {
//           return FriendItemCard(friend: friends[index]);
//         },
//       ),
//     );
//   }
// }

// class FriendItemCard extends StatelessWidget {
//   final Friend friend;

//   const FriendItemCard({Key? key, required this.friend}) : super(key: key);

//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       margin: const EdgeInsets.only(bottom: 12),
//       decoration: BoxDecoration(
//         color: Colors.transparent,
//         borderRadius: BorderRadius.circular(20),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.grey.withValues(alpha: 0.5),
//             offset: const Offset(0, 4),
//           ),
//         ],
//       ),
//       child: Material(
//         color: Colors.transparent,
//         child: InkWell(
//           onTap: () {},
//           borderRadius: BorderRadius.circular(20),
//           child: Padding(
//             padding: const EdgeInsets.all(12),
//             child: Row(
//               children: [
//                 Stack(
//                   children: [
//                     Container(
//                       width: 58,
//                       height: 58,
//                       decoration: BoxDecoration(
//                         shape: BoxShape.circle,
//                         image: DecorationImage(
//                           image: NetworkImage(friend.avatar),
//                           fit: BoxFit.cover,
//                         ),
//                       ),
//                     ),
//                     Positioned(
//                       bottom: 2,
//                       right: 2,
//                       child: Container(
//                         width: 14,
//                         height: 14,
//                         decoration: BoxDecoration(
//                           color: const Color(0xFF2ECC71),
//                           shape: BoxShape.circle,
//                           border: Border.all(color: Colors.white, width: 2),
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//                 const SizedBox(width: 14),
//                 Expanded(
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Text(
//                         friend.name,
//                         style: const TextStyle(
//                           fontSize: 16,
//                           fontWeight: FontWeight.bold,
//                           color: Color.fromARGB(255, 255, 255, 255),
//                         ),
//                       ),
//                       const SizedBox(height: 4),
//                       Text(
//                         friend.id,
//                         style: const TextStyle(
//                           fontSize: 13,
//                           color: Color.fromARGB(255, 255, 255, 255),
//                         ),
//                         maxLines: 1,
//                         overflow: TextOverflow.ellipsis,
//                       ),
//                       const SizedBox(height: 6),
//                       Container(
//                         padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
//                         decoration: BoxDecoration(
//                           color: const Color(0xFFF1F2F6),
//                           borderRadius: BorderRadius.circular(6),
//                         ),
//                         child: Text(
//                           friend.address,
//                           style: const TextStyle(
//                             fontSize: 10,
//                             fontWeight: FontWeight.w600,
//                             color: Color(0xFF747D8C),
//                           ),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//                 Container(
//                   width: 40,
//                   height: 40,
//                   decoration: const BoxDecoration(
//                     color: Color(0xFFF1F2F6),
//                     shape: BoxShape.circle,
//                   ),
//                   child: IconButton(
//                     icon: const Icon(Icons.messenger_outline_rounded, size: 18),
//                     onPressed: () {},
//                     color: const Color(0xFF2D3436),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }