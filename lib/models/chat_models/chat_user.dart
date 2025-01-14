import 'package:flutter/cupertino.dart';

class ChatUsers {
  String name;
  String message;
  String image;
  String time;

  ChatUsers(
      {required this.name,
      required this.message,
      required this.image,
      required this.time});
}

List<ChatUsers> chatUsers = [
  ChatUsers(
      name: "Jane Russel",
      message: "Awesome Setup",
      image: 'assets/person.png',
      time: "Now"),
  ChatUsers(
      name: "Glady's Murphy",
      message: "That's Great",
      image: 'assets/person1.jpeg',
      time: "Yesterday"),
  ChatUsers(
      name: "Jorge Henry",
      message: "Hey where are you?",
      image: 'assets/person2.jpeg',
      time: "31 Mar"),
  ChatUsers(
      name: "Philip Fox",
      message: "Busy! Call me in 20 mins",
      image: 'assets/person3.jpeg',
      time: "28 Mar"),
  ChatUsers(
      name: "Debra Hawkins",
      message: "Thankyou, It's awesome",
      image: 'assets/person4.jpeg',
      time: "23 Mar"),
  ChatUsers(
      name: "Jacob Pena",
      message: "will update you in evening",
      image: 'assets/person5.jpeg',
      time: "17 Mar"),
  ChatUsers(
      name: "Jacob Pena",
      message: "will update you in evening",
      image: 'assets/person6.jpeg',
      time: "17 Mar"),
  ChatUsers(
      name: "John Wick",
      message: "How are you?",
      image: 'assets/person7.jpeg',
      time: "18 Feb"),
];
