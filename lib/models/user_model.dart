class User {
  String? pin;
  String? userId;
  String? name;
  String? neoId;
  String? recoveryPass;
  String? role;
  String? networkName;
  String? registeredBy;
  String? about;
  String? image;

  User({
    this.pin,
    this.userId,
    this.name,
    this.neoId,
    this.image,
    this.recoveryPass,
    this.role,
    this.about,
    this.networkName,
    this.registeredBy,
  });

  User.fromJson(Map<String, dynamic> json) {
    pin = json['pin'] ?? "";
    name = json['name'] ?? "";
    about = json['about'] ?? "";
    image = json['image'] ?? "";
    userId = json['docId'] ?? "";
    neoId = json['neo_id'] ?? "";
    recoveryPass = json['recovery_pass'] ?? "";
    role = json['role'] ?? "user";
    networkName = json['network_name'] ?? "";
    registeredBy = json['registered_by'] ?? "self";
  }

  Map<String, dynamic> toJson() {
    return {
      'pin': pin ?? "",
      'name': name ?? "",
      'image': image ?? "",
      'docId': userId ?? "",
      'neo_id': neoId ?? "",
      'recovery_pass': recoveryPass ?? "",
      'role': role ?? "user",
      'about': about ?? "",
      'network_name': networkName ?? "",
      'registered_by': registeredBy ?? "self",
    };
  }
}
