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
@property (nonatomic, assign) double smoothedAngle;

@end

@implementation TTSAudioEngine

- (instancetype)init {
    self = [super init];
    if (self) {
        _speechSynthesizer = [[NSSpeechSynthesizer alloc] init];
        _lastSpokenAngle = -1000.0; // Initialize to impossible value
        _lastUpdateTime = 0.0;
        _isActive = NO;
        _smoothedAngle = 0.0;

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

    // Smooth the angle to reduce noise (5% new data, 95% historical)
    self.smoothedAngle = 0.05 * angle + 0.95 * self.smoothedAngle;

    double currentTime = CACurrentMediaTime();

    // Don't speak if we're already speaking
    if ([self.speechSynthesizer isSpeaking]) {
        return;
    }

    // Calculate angle change since last spoken
    double angleDelta = fabs(self.smoothedAngle - self.lastSpokenAngle);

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
        // Round to nearest degree for cleaner speech
        int roundedAngle = (int)round(self.smoothedAngle);

        // Create speech string
        NSString *speechText = [NSString stringWithFormat:@"%d degrees", roundedAngle];

        // Speak the angle
        [self.speechSynthesizer startSpeakingString:speechText];

        // Update tracking variables
        self.lastSpokenAngle = self.smoothedAngle;
        self.lastUpdateTime = currentTime;

        NSLog(@"TTS: Speaking angle %d degrees (actual: %.2f)", roundedAngle, angle);
    }
}

@end
