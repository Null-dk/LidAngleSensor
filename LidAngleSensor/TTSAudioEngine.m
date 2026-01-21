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

        // Default settings
        _filteringEnabled = YES;           // Enable filtering by default
        _angleThreshold = 5.0;             // 5 degrees default
        _velocityThreshold = 2.0;          // 2 deg/s default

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
    BOOL shouldSpeak = NO;

    // Check angle threshold
    BOOL angleConditionMet = angleDelta >= self.angleThreshold;

    // Check cooldown (at least 1 second between announcements)
    BOOL cooldownMet = (currentTime - self.lastUpdateTime) >= 1.0;

    // Check velocity threshold (if filtering enabled)
    BOOL velocityConditionMet = YES;
    if (self.filteringEnabled) {
        velocityConditionMet = velocity > self.velocityThreshold;
    }

    // All conditions must be met
    if (angleConditionMet && cooldownMet && velocityConditionMet) {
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

        NSLog(@"TTS: Speaking angle %d degrees (raw: %.1f, velocity: %.1f)", roundedAngle, angle, velocity);
    }
}

@end
