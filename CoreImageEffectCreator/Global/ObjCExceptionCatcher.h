#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface ObjCExceptionCatcher : NSObject

/// Executes the block and returns YES on success, NO if an NSException was thrown.
/// If an exception occurs, it is passed to the error handler (if provided).
+ (BOOL)tryBlock:(void (NS_NOESCAPE ^)(void))block
           error:(void (NS_NOESCAPE ^ _Nullable)(NSException *exception))errorHandler;

@end

NS_ASSUME_NONNULL_END
