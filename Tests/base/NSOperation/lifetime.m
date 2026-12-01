#import <Foundation/NSArray.h>
#import <Foundation/NSAutoreleasePool.h>
#import <Foundation/NSDate.h>
#import <Foundation/NSOperation.h>
#import <Foundation/NSThread.h>
#import "ObjectTesting.h"

/* Like Apple's, an NSOperationQueue keeps itself alive while it has
 * operations, so code can create a queue, add operations and let go of it.
 * Before, only a worker thread retained the queue, and a worker thread exits
 * after being idle for a few seconds, so a queue could be deallocated with
 * operations still pending (e.g. while an asynchronous operation waits for
 * something) and then crash.
 */

@interface FlagOperation : NSOperation
{
  BOOL ran;
}
- (BOOL) ran;
@end

@implementation FlagOperation
- (void) main
{
  ran = YES;
}

- (BOOL) ran
{
  return ran;
}
@end

static BOOL
waitUntilFinished(NSOperation *op)
{
  NSDate *limit = [NSDate dateWithTimeIntervalSinceNow: 5.0];

  while (NO == [op isFinished] && [limit timeIntervalSinceNow] > 0.0)
    {
      [NSThread sleepForTimeInterval: 0.01];
    }
  return [op isFinished];
}

int main()
{
  NSAutoreleasePool *arp = [NSAutoreleasePool new];
  NSOperationQueue *q;
  NSOperation *dependency;
  FlagOperation *op;
  NSUInteger count;

  START_SET("NSOperationQueue lifetime")

  /* An operation with an unfinished dependency is pending but not started,
   * so no worker thread exists to retain the queue.
   */
  q = [NSOperationQueue new];
  dependency = [NSOperation new];
  op = [FlagOperation new];
  [op addDependency: dependency];
  count = [q retainCount];
  [q addOperation: op];
  PASS([q retainCount] == count + 1,
    "-addOperation: retains the queue while it has an operation");
  [q release];
  [dependency start];
  PASS(waitUntilFinished(op) && [op ran],
    "a pending operation runs after the queue's creator releases it");
  [op release];
  [dependency release];

  q = [NSOperationQueue new];
  dependency = [NSOperation new];
  op = [FlagOperation new];
  [op addDependency: dependency];
  count = [q retainCount];
  [q addOperations: [NSArray arrayWithObject: op] waitUntilFinished: NO];
  PASS([q retainCount] == count + 1,
    "-addOperations:waitUntilFinished: retains the queue while it has an operation");
  [q release];
  [dependency start];
  PASS(waitUntilFinished(op) && [op ran],
    "a pending operation added in an array runs after the queue's creator releases it");
  [op release];
  [dependency release];

  END_SET("NSOperationQueue lifetime")

  [arp release];
  return 0;
}
