#!/bin/bash
# class_replaceMethod of the Objective-C runtime (GCC and its libobjc) answers the questions.
rm -rf work && mkdir work && cp -r host.m shop.h v2 misfit work/ && cd work
cc="gcc-14 -x objective-c -std=gnu11 -O2 -I . -w"
for v in v2 misfit; do $cc -shared -fPIC $v/patch.m -o $v.so -lobjc || exit 1; done
$cc -rdynamic host.m -o host -lobjc -ldl -lpthread || exit 1
echo "objective-c: $(gcc-14 --version | head -n 1), GNU libobjc"
./host
