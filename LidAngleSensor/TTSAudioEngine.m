//
//  TTSAudioEngine.m
//  LidAngleSensor
//
//  Text-to-speech audio engine for lid angle
//

#import "TTSAudioEngine.h"
#import <QuartzCore/QuartzCore.h>

@interface TTSAudioEngine ()

@property (nonatomic, strong) NSSpeechSynthesizer *speechSynthesizer;
@property (nonatomic, assign) double lastSpokenAngle;
@property (nonatomic, assign) double lastUpdateTime;
@property (nonatomic, assign) BOOL isActive;

@end

@implementation TTSAudioEngine

- (instancetype)init {
    self = [super init];
    if (self) {
        _speechSynthesizer = [[NSSpeechSynthesizer alloc] init];
        _lastSpokenAngle = -1000.0; // Initialize to impossible value
        _lastUpdateTime = 0.0;
        _isActive = NO;

        // Set speech rate (words per minute) - adjust for faster/slower speech
        [_speechSynthesizer setRate:200]; // Default is 180-220
    }
    return self;
}

- (void)start {
    self.isActive = YES;
    self.lastSpokenAngle = -1000.0;
    NSLog(@"TTSAudioEngine started");
}

- (void)stop {
    self.isActive = NO;
    if ([self.speechSynthesizer isSpeaking]) {
        [self.speechSynthesizer stopSpeaking];
    }
    NSLog(@"TTSAudioEngine stopped");
}

- (void)updateWithLidAngle:(double)angle velocity:(double)velocity {
    if (!self.isActive) {
        return;
    }

    double currentTime = CACurrentMediaTime();

    // Don't speak if we're already speaking
    if ([self.speechSynthesizer isSpeaking]) {
        return;
    }

    // Calculate angle change since last spoken (using raw angle to match display)
    double angleDelta = fabs(angle - self.lastSpokenAngle);

    // Determine if we should speak based on angle change
    // Use larger threshold (5 degrees) to avoid reacting to minor bumps/movements
    BOOL shouldSpeak = NO;
    double angleThreshold = 5.0; // degrees

    // Only speak if:
    // 1. Significant angle change (> 5 degrees)
    // 2. At least 1 second has passed since last speech
    // 3. There's actual movement (velocity > 2 deg/s to filter out noise)
    if (angleDelta >= angleThreshold &&
        (currentTime - self.lastUpdateTime) >= 1.0 &&
        velocity > 2.0) {
        shouldSpeak = YES;
    }

    if (shouldSpeak) {
        // Round to nearest degree for cleaner speech (matches display format)
        int roundedAngle = (int)round(angle);

        // Create speech string
        NSString *speechText = [NSString stringWithFormat:@"%d degrees", roundedAngle];

        // Speak the angle
        [self.speechSynthesizer startSpeakingString:speechText];

        // Update tracking variables with raw angle
        self.lastSpokenAngle = angle;
        self.lastUpdateTime = currentTime;

        NSLog(@"TTS: Speaking angle %d degrees (raw: %.1f)", roundedAngle, angle);
    }
}

@end
