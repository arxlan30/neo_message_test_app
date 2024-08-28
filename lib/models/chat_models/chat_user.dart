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
      image: "https://plus.unsplash.com/premium_photo-1689568158814-3b8e9c1a9618?q=80&w=1887&auto=format&fit=crop&ixlib=rb-4.0.3&ixid=M3wxMjA3fDB8MHxwaG90by1wYWdlfHx8fGVufDB8fHx8fA%3D%3D",
      time: "Now"),
  ChatUsers(
      name: "Glady's Murphy",
      message: "That's Great",
      image: "https://images.unsplash.com/photo-1500648767791-00dcc994a43e?q=80&w=1887&auto=format&fit=crop&ixlib=rb-4.0.3&ixid=M3wxMjA3fDB8MHxwaG90by1wYWdlfHx8fGVufDB8fHx8fA%3D%3D",
      time: "Yesterday"),
  ChatUsers(
      name: "Jorge Henry",
      message: "Hey where are you?",
      image: "https://images.unsplash.com/photo-1494790108377-be9c29b29330?q=80&w=1887&auto=format&fit=crop&ixlib=rb-4.0.3&ixid=M3wxMjA3fDB8MHxwaG90by1wYWdlfHx8fGVufDB8fHx8fA%3D%3D",
      time: "31 Mar"),
  ChatUsers(
      name: "Philip Fox",
      message: "Busy! Call me in 20 mins",
      image: "https://i.pravatar.cc/300?u=e52552f4-835d-4dbe-ba77-b076e659774d",
      time: "28 Mar"),
  ChatUsers(
      name: "Debra Hawkins",
      message: "Thankyou, It's awesome",
      image: "https://plus.unsplash.com/premium_photo-1689565611422-b2156cc65e47?q=80&w=2070&auto=format&fit=crop&ixlib=rb-4.0.3&ixid=M3wxMjA3fDB8MHxwaG90by1wYWdlfHx8fGVufDB8fHx8fA%3D%3D",
      time: "23 Mar"),
  ChatUsers(
      name: "Jacob Pena",
      message: "will update you in evening",
      image: "https://images.unsplash.com/photo-1560250097-0b93528c311a?q=80&w=1887&auto=format&fit=crop&ixlib=rb-4.0.3&ixid=M3wxMjA3fDB8MHxwaG90by1wYWdlfHx8fGVufDB8fHx8fA%3D%3D",
      time: "17 Mar"),
  ChatUsers(
      name: "Andrey Jones",
      message: "Can you please share the file?",
      image: "https://images.unsplash.com/photo-1573497019940-1c28c88b4f3e?q=80&w=1887&auto=format&fit=crop&ixlib=rb-4.0.3&ixid=M3wxMjA3fDB8MHxwaG90by1wYWdlfHx8fGVufDB8fHx8fA%3D%3D",
      time: "24 Feb"),
  ChatUsers(
      name: "John Wick",
      message: "How are you?",
      image: "https://images.unsplash.com/photo-1568602471122-7832951cc4c5?q=80&w=2070&auto=format&fit=crop&ixlib=rb-4.0.3&ixid=M3wxMjA3fDB8MHxwaG90by1wYWdlfHx8fGVufDB8fHx8fA%3D%3D",
      time: "18 Feb"),
];
