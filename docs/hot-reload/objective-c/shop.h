#import <objc/runtime.h>
#include <stdio.h>

@interface Root {
    Class isa;
}
+ (id)alloc;
@end
