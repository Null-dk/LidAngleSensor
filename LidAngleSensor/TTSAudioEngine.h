//
//  TTSAudioEngine.h
//  LidAngleSensor
//
//  Text-to-speech audio engine for lid angle
//

#import <Foundation/Foundation.h>
#import <AppKit/AppKit.h>

@interface TTSAudioEngine : NSObject

@property (nonatomic, assign, readonly) BOOL isActive;

// Initialize the TTS engine
- (instancetype)init;

// Start the audio engine
- (void)start;

// Stop the audio engine
- (void)stop;

// Update with current lid angle and velocity
// Will speak the angle when significant changes are detected
- (void)updateWithLidAngle:(double)angle velocity:(double)velocity;

@end
