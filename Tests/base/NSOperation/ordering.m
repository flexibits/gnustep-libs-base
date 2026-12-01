#import <Foundation/NSArray.h>
#import <Foundation/NSAutoreleasePool.h>
#import <Foundation/NSLock.h>
#import <Foundation/NSOperation.h>
#import <Foundation/NSValue.h>
#import "ObjectTesting.h"

/* Like Apple's, the main queue is serial, and a queue whose underlying
 * dispatch queue is serial runs its operations in the order they were added.
 */

int main()
{
  NSAutoreleasePool *arp = [NSAutoreleasePool new];

  START_SET("NSOperationQueue ordering")

  PASS([[NSOperationQueue mainQueue] maxConcurrentOperationCount] == 1,
    "the main queue is serial");

#if HAVE_DISPATCH_H || HAVE_DISPATCH_DISPATCH_H
  {
    NSOperationQueue *q = [NSOperationQueue new];
    dispatch_queue_t serial;
    NSMutableArray *order = [NSMutableArray array];
    NSMutableArray *expected = [NSMutableArray array];
    NSLock *lock = [NSLock new];
    int i;

    serial = dispatch_queue_create("ordering", DISPATCH_QUEUE_SERIAL);
    [q setUnderlyingQueue: serial];
    for (i = 0; i < 200; i++)
      {
        NSNumber *n = [NSNumber numberWithInt: i];

        [expected addObject: n];
        [q addOperationWithBlock: ^{
          [lock lock];
          [order addObject: n];
          [lock unlock];
        }];
      }
    [q waitUntilAllOperationsAreFinished];
    PASS([order isEqual: expected],
      "a serial underlying queue runs operations in the order they were added");

    [q release];
    dispatch_release(serial);
    [lock release];
  }
#endif

  END_SET("NSOperationQueue ordering")

  [arp release];
  return 0;
}
