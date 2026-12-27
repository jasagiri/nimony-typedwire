// The part of the program that is never replaced.
import 'dart:async';

import 'shop.dart';

final cart = Cart();

// A counter that does not live in the replaced file.
int outside = 0;

void main() {
  loop(); // never returns
  again(); // never returns either
  Timer.periodic(const Duration(milliseconds: 100), (_) {
    try {
      tick(cart, ++outside);
    } catch (error) {
      print('E ${error.toString().split('\n').first}');
    }
  });
}
