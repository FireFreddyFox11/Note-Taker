// ignore_for_file: file_names

class Tasks {
  String text;
  double quantity;

  Tasks(this.text, this.quantity);

  String get getText => text;
  double get getQuantity => quantity;

  factory Tasks.fromJson(Map<String, dynamic> json) {
    return Tasks(
      json['text'] as String,
      (json['quantity'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'text': text,
      'quantity': quantity,
    };
  }
}
