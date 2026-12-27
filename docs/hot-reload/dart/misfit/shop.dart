class Cart {
  String price = 'five';
  int discount = 7;
}

int count = 0;
String loopWord = '-';
String againWord = '-';

// Never returns, and is not told of a change.
Future<void> loop() async {
  while (true) {
    loopWord = 'new';
    await Future.delayed(const Duration(milliseconds: 20));
  }
}

// Never returns either, but each round starts the next one by calling itself by name.
Future<void> again() async {
  againWord = 'new';
  await Future.delayed(const Duration(milliseconds: 20));
  again();
}

void tick(Cart cart, int outside) {
  count++;
  print('T word=misfit count=$count outside=$outside loop=$loopWord again=$againWord price=${cart.price} discount=${cart.discount}');
}
