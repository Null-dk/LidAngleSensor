//
//  AppDelegate.m
//  LidAngleSensor
//
//  Created by Sam on 2025-09-06.
//

#import "AppDelegate.h"
#import "LidAngleSensor.h"
#import "CreakAudioEngine.h"
#import "ThereminAudioEngine.h"
#import "TTSAudioEngine.h"
#import "NSLabel.h"

typedef NS_ENUM(NSInteger, AudioMode) {
    AudioModeCreak,
    AudioModeTheremin,
    AudioModeTTS
};

@interface AppDelegate ()
@property (strong, nonatomic) LidAngleSensor *lidSensor;
@property (strong, nonatomic) CreakAudioEngine *creakAudioEngine;
@property (strong, nonatomic) ThereminAudioEngine *thereminAudioEngine;
@property (strong, nonatomic) TTSAudioEngine *ttsAudioEngine;
@property (strong, nonatomic) NSLabel *angleLabel;
@property (strong, nonatomic) NSLabel *statusLabel;
@property (strong, nonatomic) NSLabel *velocityLabel;
@property (strong, nonatomic) NSLabel *audioStatusLabel;
@property (strong, nonatomic) NSButton *audioToggleButton;
@property (strong, nonatomic) NSButton *customSoundButton;
@property (strong, nonatomic) NSSegmentedControl *modeSelector;
@property (strong, nonatomic) NSLabel *modeLabel;
@property (strong, nonatomic) NSTimer *updateTimer;
@property (nonatomic, assign) AudioMode currentAudioMode;

// TTS settings controls
@property (strong, nonatomic) NSButton *ttsFilteringCheckbox;
@property (strong, nonatomic) NSSlider *ttsAngleSlider;
@property (strong, nonatomic) NSLabel *ttsAngleLabel;
@property (strong, nonatomic) NSLabel *ttsSettingsLabel;
@end

@implementation AppDelegate

- (void)applicationDidFinishLaunching:(NSNotification *)aNotification {
    self.currentAudioMode = AudioModeCreak; // Default to creak mode
    [self createWindow];
    [self initializeLidSensor];
    [self initializeAudioEngines];
    [self startUpdatingDisplay];
}

- (void)applicationWillTerminate:(NSNotification *)aNotification {
    [self.updateTimer invalidate];
    [self.lidSensor stopLidAngleUpdates];
    [self.creakAudioEngine stopEngine];
    [self.thereminAudioEngine stopEngine];
    [self.ttsAudioEngine stop];
}

- (BOOL)applicationSupportsSecureRestorableState:(NSApplication *)app {
    return YES;
}

- (void)createWindow {
    // Create the main window (taller to accommodate mode selection and audio controls)
    NSRect windowFrame = NSMakeRect(100, 100, 450, 640);
    self.window = [[NSWindow alloc] initWithContentRect:windowFrame
                                              styleMask:NSWindowStyleMaskTitled | 
                                                       NSWindowStyleMaskClosable | 
                                                       NSWindowStyleMaskMiniaturizable
                                                backing:NSBackingStoreBuffered
                                                  defer:NO];
    
    [self.window setTitle:@"MacBook Lid Angle Sensor"];
    [self.window makeKeyAndOrderFront:nil];
    [self.window center];
    
    // Create the content view
    NSView *contentView = [[NSView alloc] initWithFrame:windowFrame];
    [self.window setContentView:contentView];
    
    // Create angle display label with tabular numbers (larger, light font)
    self.angleLabel = [[NSLabel alloc] init];
    [self.angleLabel setStringValue:@"Initializing..."];
    [self.angleLabel setFont:[NSFont monospacedDigitSystemFontOfSize:48 weight:NSFontWeightLight]];
    [self.angleLabel setAlignment:NSTextAlignmentCenter];
    [self.angleLabel setTextColor:[NSColor systemBlueColor]];
    [contentView addSubview:self.angleLabel];
    
    // Create velocity display label with tabular numbers
    self.velocityLabel = [[NSLabel alloc] init];
    [self.velocityLabel setStringValue:@"Velocity: 00 deg/s"];
    [self.velocityLabel setFont:[NSFont monospacedDigitSystemFontOfSize:14 weight:NSFontWeightRegular]];
    [self.velocityLabel setAlignment:NSTextAlignmentCenter];
    [contentView addSubview:self.velocityLabel];
    
    // Create status label
    self.statusLabel = [[NSLabel alloc] init];
    [self.statusLabel setStringValue:@"Detecting sensor..."];
    [self.statusLabel setFont:[NSFont systemFontOfSize:14]];
    [self.statusLabel setAlignment:NSTextAlignmentCenter];
    [self.statusLabel setTextColor:[NSColor secondaryLabelColor]];
    [contentView addSubview:self.statusLabel];
    
    // Create audio toggle button
    self.audioToggleButton = [[NSButton alloc] init];
    [self.audioToggleButton setTitle:@"Start Audio"];
    [self.audioToggleButton setBezelStyle:NSBezelStyleRounded];
    [self.audioToggleButton setTarget:self];
    [self.audioToggleButton setAction:@selector(toggleAudio:)];
    [self.audioToggleButton setTranslatesAutoresizingMaskIntoConstraints:NO];
    [contentView addSubview:self.audioToggleButton];
    
    // Create audio status label
    self.audioStatusLabel = [[NSLabel alloc] init];
    [self.audioStatusLabel setStringValue:@""];
    [self.audioStatusLabel setFont:[NSFont systemFontOfSize:14]];
    [self.audioStatusLabel setAlignment:NSTextAlignmentCenter];
    [self.audioStatusLabel setTextColor:[NSColor secondaryLabelColor]];
    [contentView addSubview:self.audioStatusLabel];
    
    // Create mode label
    self.modeLabel = [[NSLabel alloc] init];
    [self.modeLabel setStringValue:@"Audio Mode:"];
    [self.modeLabel setFont:[NSFont systemFontOfSize:14 weight:NSFontWeightMedium]];
    [self.modeLabel setAlignment:NSTextAlignmentCenter];
    [self.modeLabel setTextColor:[NSColor labelColor]];
    [contentView addSubview:self.modeLabel];
    
    // Create mode selector
    self.modeSelector = [[NSSegmentedControl alloc] init];
    [self.modeSelector setSegmentCount:3];
    [self.modeSelector setLabel:@"Creak" forSegment:0];
    [self.modeSelector setLabel:@"Theremin" forSegment:1];
    [self.modeSelector setLabel:@"TTS" forSegment:2];
    [self.modeSelector setSelectedSegment:0]; // Default to creak
    [self.modeSelector setTarget:self];
    [self.modeSelector setAction:@selector(modeChanged:)];
    [self.modeSelector setTranslatesAutoresizingMaskIntoConstraints:NO];
    [contentView addSubview:self.modeSelector];

    // Create custom sound button (only for Creak mode)
    self.customSoundButton = [[NSButton alloc] init];
    [self.customSoundButton setTitle:@"Custom Sound..."];
    [self.customSoundButton setBezelStyle:NSBezelStyleRounded];
    [self.customSoundButton setTarget:self];
    [self.customSoundButton setAction:@selector(selectCustomSound:)];
    [self.customSoundButton setTranslatesAutoresizingMaskIntoConstraints:NO];
    [contentView addSubview:self.customSoundButton];

    // Create TTS settings label (only for TTS mode)
    self.ttsSettingsLabel = [[NSLabel alloc] init];
    [self.ttsSettingsLabel setStringValue:@"TTS Settings:"];
    [self.ttsSettingsLabel setFont:[NSFont systemFontOfSize:12 weight:NSFontWeightMedium]];
    [self.ttsSettingsLabel setAlignment:NSTextAlignmentLeft];
    [self.ttsSettingsLabel setTextColor:[NSColor labelColor]];
    [self.ttsSettingsLabel setHidden:YES]; // Hidden by default
    [contentView addSubview:self.ttsSettingsLabel];

    // Create TTS filtering checkbox (only for TTS mode)
    self.ttsFilteringCheckbox = [[NSButton alloc] init];
    [self.ttsFilteringCheckbox setButtonType:NSButtonTypeSwitch];
    [self.ttsFilteringCheckbox setTitle:@"Enable velocity filtering"];
    [self.ttsFilteringCheckbox setState:NSControlStateValueOn]; // On by default
    [self.ttsFilteringCheckbox setTarget:self];
    [self.ttsFilteringCheckbox setAction:@selector(ttsFilteringChanged:)];
    [self.ttsFilteringCheckbox setTranslatesAutoresizingMaskIntoConstraints:NO];
    [self.ttsFilteringCheckbox setHidden:YES]; // Hidden by default
    [contentView addSubview:self.ttsFilteringCheckbox];

    // Create TTS angle threshold label
    self.ttsAngleLabel = [[NSLabel alloc] init];
    [self.ttsAngleLabel setStringValue:@"Trigger angle: 5°"];
    [self.ttsAngleLabel setFont:[NSFont systemFontOfSize:12]];
    [self.ttsAngleLabel setAlignment:NSTextAlignmentLeft];
    [self.ttsAngleLabel setTextColor:[NSColor secondaryLabelColor]];
    [self.ttsAngleLabel setHidden:YES]; // Hidden by default
    [contentView addSubview:self.ttsAngleLabel];

    // Create TTS angle threshold slider (only for TTS mode)
    self.ttsAngleSlider = [[NSSlider alloc] init];
    [self.ttsAngleSlider setMinValue:1.0];
    [self.ttsAngleSlider setMaxValue:20.0];
    [self.ttsAngleSlider setDoubleValue:5.0]; // Default 5 degrees
    [self.ttsAngleSlider setTarget:self];
    [self.ttsAngleSlider setAction:@selector(ttsAngleSliderChanged:)];
    [self.ttsAngleSlider setTranslatesAutoresizingMaskIntoConstraints:NO];
    [self.ttsAngleSlider setHidden:YES]; // Hidden by default
    [contentView addSubview:self.ttsAngleSlider];

    // Set up auto layout constraints
    [NSLayoutConstraint activateConstraints:@[
        // Angle label (main display, now at top)
        [self.angleLabel.topAnchor constraintEqualToAnchor:contentView.topAnchor constant:40],
        [self.angleLabel.centerXAnchor constraintEqualToAnchor:contentView.centerXAnchor],
        [self.angleLabel.widthAnchor constraintLessThanOrEqualToAnchor:contentView.widthAnchor constant:-40],
        
        // Velocity label
        [self.velocityLabel.topAnchor constraintEqualToAnchor:self.angleLabel.bottomAnchor constant:15],
        [self.velocityLabel.centerXAnchor constraintEqualToAnchor:contentView.centerXAnchor],
        [self.velocityLabel.widthAnchor constraintLessThanOrEqualToAnchor:contentView.widthAnchor constant:-40],
        
        // Status label
        [self.statusLabel.topAnchor constraintEqualToAnchor:self.velocityLabel.bottomAnchor constant:15],
        [self.statusLabel.centerXAnchor constraintEqualToAnchor:contentView.centerXAnchor],
        [self.statusLabel.widthAnchor constraintLessThanOrEqualToAnchor:contentView.widthAnchor constant:-40],
        
        // Audio toggle button
        [self.audioToggleButton.topAnchor constraintEqualToAnchor:self.statusLabel.bottomAnchor constant:25],
        [self.audioToggleButton.centerXAnchor constraintEqualToAnchor:contentView.centerXAnchor],
        [self.audioToggleButton.widthAnchor constraintEqualToConstant:120],
        [self.audioToggleButton.heightAnchor constraintEqualToConstant:32],
        
        // Audio status label
        [self.audioStatusLabel.topAnchor constraintEqualToAnchor:self.audioToggleButton.bottomAnchor constant:15],
        [self.audioStatusLabel.centerXAnchor constraintEqualToAnchor:contentView.centerXAnchor],
        [self.audioStatusLabel.widthAnchor constraintLessThanOrEqualToAnchor:contentView.widthAnchor constant:-40],
        
        // Mode label
        [self.modeLabel.topAnchor constraintEqualToAnchor:self.audioStatusLabel.bottomAnchor constant:25],
        [self.modeLabel.centerXAnchor constraintEqualToAnchor:contentView.centerXAnchor],
        [self.modeLabel.widthAnchor constraintLessThanOrEqualToAnchor:contentView.widthAnchor constant:-40],
        
        // Mode selector
        [self.modeSelector.topAnchor constraintEqualToAnchor:self.modeLabel.bottomAnchor constant:10],
        [self.modeSelector.centerXAnchor constraintEqualToAnchor:contentView.centerXAnchor],
        [self.modeSelector.widthAnchor constraintEqualToConstant:250],
        [self.modeSelector.heightAnchor constraintEqualToConstant:28],

        // Custom sound button
        [self.customSoundButton.topAnchor constraintEqualToAnchor:self.modeSelector.bottomAnchor constant:15],
        [self.customSoundButton.centerXAnchor constraintEqualToAnchor:contentView.centerXAnchor],
        [self.customSoundButton.widthAnchor constraintEqualToConstant:150],
        [self.customSoundButton.heightAnchor constraintEqualToConstant:28],

        // TTS settings label
        [self.ttsSettingsLabel.topAnchor constraintEqualToAnchor:self.modeSelector.bottomAnchor constant:15],
        [self.ttsSettingsLabel.leadingAnchor constraintEqualToAnchor:contentView.leadingAnchor constant:30],
        [self.ttsSettingsLabel.trailingAnchor constraintLessThanOrEqualToAnchor:contentView.trailingAnchor constant:-30],

        // TTS filtering checkbox
        [self.ttsFilteringCheckbox.topAnchor constraintEqualToAnchor:self.ttsSettingsLabel.bottomAnchor constant:8],
        [self.ttsFilteringCheckbox.leadingAnchor constraintEqualToAnchor:contentView.leadingAnchor constant:40],
        [self.ttsFilteringCheckbox.trailingAnchor constraintLessThanOrEqualToAnchor:contentView.trailingAnchor constant:-40],

        // TTS angle label
        [self.ttsAngleLabel.topAnchor constraintEqualToAnchor:self.ttsFilteringCheckbox.bottomAnchor constant:10],
        [self.ttsAngleLabel.leadingAnchor constraintEqualToAnchor:contentView.leadingAnchor constant:40],
        [self.ttsAngleLabel.trailingAnchor constraintLessThanOrEqualToAnchor:contentView.trailingAnchor constant:-40],

        // TTS angle slider
        [self.ttsAngleSlider.topAnchor constraintEqualToAnchor:self.ttsAngleLabel.bottomAnchor constant:5],
        [self.ttsAngleSlider.leadingAnchor constraintEqualToAnchor:contentView.leadingAnchor constant:40],
        [self.ttsAngleSlider.trailingAnchor constraintEqualToAnchor:contentView.trailingAnchor constant:-40],
        [self.ttsAngleSlider.bottomAnchor constraintLessThanOrEqualToAnchor:contentView.bottomAnchor constant:-20]
    ]];
}

- (void)initializeLidSensor {
    self.lidSensor = [[LidAngleSensor alloc] init];
    
    if (self.lidSensor.isAvailable) {
        [self.statusLabel setStringValue:@"Sensor detected - Reading angle..."];
        [self.statusLabel setTextColor:[NSColor systemGreenColor]];
    } else {
        [self.statusLabel setStringValue:@"Lid angle sensor not available on this device"];
        [self.statusLabel setTextColor:[NSColor systemRedColor]];
        [self.angleLabel setStringValue:@"Not Available"];
        [self.angleLabel setTextColor:[NSColor systemRedColor]];
    }
}

- (void)initializeAudioEngines {
    self.creakAudioEngine = [[CreakAudioEngine alloc] init];
    self.thereminAudioEngine = [[ThereminAudioEngine alloc] init];
    self.ttsAudioEngine = [[TTSAudioEngine alloc] init];

    if (self.creakAudioEngine && self.thereminAudioEngine && self.ttsAudioEngine) {
        [self.audioStatusLabel setStringValue:@""];
    } else {
        [self.audioStatusLabel setStringValue:@"Audio initialization failed"];
        [self.audioStatusLabel setTextColor:[NSColor systemRedColor]];
        [self.audioToggleButton setEnabled:NO];
    }
}

- (IBAction)toggleAudio:(id)sender {
    id currentEngine = [self currentAudioEngine];
    if (!currentEngine) {
        return;
    }

    // Handle TTS engine differently (uses start/stop instead of startEngine/stopEngine)
    if (self.currentAudioMode == AudioModeTTS) {
        TTSAudioEngine *ttsEngine = (TTSAudioEngine *)currentEngine;
        if (ttsEngine.isActive) {
            [ttsEngine stop];
            [self.audioToggleButton setTitle:@"Start Audio"];
            [self.audioStatusLabel setStringValue:@""];
        } else {
            [ttsEngine start];
            [self.audioToggleButton setTitle:@"Stop Audio"];
            [self.audioStatusLabel setStringValue:@"TTS Mode: Speak on angle change"];
        }
    } else {
        if ([currentEngine isEngineRunning]) {
            [currentEngine stopEngine];
            [self.audioToggleButton setTitle:@"Start Audio"];
            [self.audioStatusLabel setStringValue:@""];
        } else {
            [currentEngine startEngine];
            [self.audioToggleButton setTitle:@"Stop Audio"];
            [self.audioStatusLabel setStringValue:@""];
        }
    }
}

- (IBAction)modeChanged:(id)sender {
    NSSegmentedControl *control = (NSSegmentedControl *)sender;
    AudioMode newMode = (AudioMode)control.selectedSegment;

    // Determine if current engine was running
    id currentEngine = [self currentAudioEngine];
    BOOL wasRunning = NO;
    if (self.currentAudioMode == AudioModeTTS) {
        TTSAudioEngine *ttsEngine = (TTSAudioEngine *)currentEngine;
        wasRunning = ttsEngine.isActive;
        if (wasRunning) {
            [ttsEngine stop];
        }
    } else {
        wasRunning = [currentEngine isEngineRunning];
        if (wasRunning) {
            [currentEngine stopEngine];
        }
    }

    // Update mode
    self.currentAudioMode = newMode;

    // Show/hide custom sound button based on mode
    [self.customSoundButton setHidden:(newMode != AudioModeCreak)];

    // Show/hide TTS settings controls based on mode
    BOOL isTTSMode = (newMode == AudioModeTTS);
    [self.ttsSettingsLabel setHidden:!isTTSMode];
    [self.ttsFilteringCheckbox setHidden:!isTTSMode];
    [self.ttsAngleLabel setHidden:!isTTSMode];
    [self.ttsAngleSlider setHidden:!isTTSMode];

    // Start new engine if the previous one was running
    if (wasRunning) {
        id newEngine = [self currentAudioEngine];
        if (newMode == AudioModeTTS) {
            TTSAudioEngine *ttsEngine = (TTSAudioEngine *)newEngine;
            [ttsEngine start];
            [self.audioStatusLabel setStringValue:@"TTS Mode: Speak on angle change"];
        } else {
            [newEngine startEngine];
        }
        [self.audioToggleButton setTitle:@"Stop Audio"];
    } else {
        [self.audioToggleButton setTitle:@"Start Audio"];
    }

    if (!wasRunning) {
        [self.audioStatusLabel setStringValue:@""];
    }
}

- (IBAction)selectCustomSound:(id)sender {
    NSOpenPanel *openPanel = [NSOpenPanel openPanel];
    [openPanel setCanChooseFiles:YES];
    [openPanel setCanChooseDirectories:NO];
    [openPanel setAllowsMultipleSelection:NO];
    [openPanel setAllowedFileTypes:@[@"wav", @"mp3", @"m4a", @"aiff", @"aif"]];
    [openPanel setTitle:@"Select Custom Sound File"];
    [openPanel setPrompt:@"Select"];

    [openPanel beginSheetModalForWindow:self.window completionHandler:^(NSInteger result) {
        if (result == NSModalResponseOK) {
            NSURL *fileURL = [openPanel URL];
            if (fileURL) {
                BOOL success = [self.creakAudioEngine loadCustomSoundFile:fileURL];
                if (success) {
                    [self.audioStatusLabel setStringValue:[NSString stringWithFormat:@"Loaded: %@", [fileURL lastPathComponent]]];
                    [self.audioStatusLabel setTextColor:[NSColor systemGreenColor]];

                    // Reset color after 3 seconds
                    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                        [self.audioStatusLabel setTextColor:[NSColor secondaryLabelColor]];
                    });
                } else {
                    [self.audioStatusLabel setStringValue:@"Failed to load custom sound"];
                    [self.audioStatusLabel setTextColor:[NSColor systemRedColor]];
                }
            }
        }
    }];
}

- (IBAction)ttsFilteringChanged:(id)sender {
    NSButton *checkbox = (NSButton *)sender;
    BOOL enabled = (checkbox.state == NSControlStateValueOn);
    self.ttsAudioEngine.filteringEnabled = enabled;
    NSLog(@"TTS filtering %@", enabled ? @"enabled" : @"disabled");
}

- (IBAction)ttsAngleSliderChanged:(id)sender {
    NSSlider *slider = (NSSlider *)sender;
    double angleValue = slider.doubleValue;
    self.ttsAudioEngine.angleThreshold = angleValue;
    [self.ttsAngleLabel setStringValue:[NSString stringWithFormat:@"Trigger angle: %.0f°", angleValue]];
    NSLog(@"TTS angle threshold set to %.0f degrees", angleValue);
}

- (id)currentAudioEngine {
    switch (self.currentAudioMode) {
        case AudioModeCreak:
            return self.creakAudioEngine;
        case AudioModeTheremin:
            return self.thereminAudioEngine;
        case AudioModeTTS:
            return self.ttsAudioEngine;
        default:
            return self.creakAudioEngine;
    }
}

- (void)startUpdatingDisplay {
    // Update every 16ms (60Hz) for smooth real-time audio and display updates
    self.updateTimer = [NSTimer scheduledTimerWithTimeInterval:0.016
                                                        target:self
                                                      selector:@selector(updateAngleDisplay)
                                                      userInfo:nil
                                                       repeats:YES];
}

- (void)updateAngleDisplay {
    if (!self.lidSensor.isAvailable) {
        return;
    }
    
    double angle = [self.lidSensor lidAngle];
    
    if (angle == -2.0) {
        [self.angleLabel setStringValue:@"Read Error"];
        [self.angleLabel setTextColor:[NSColor systemOrangeColor]];
        [self.statusLabel setStringValue:@"Failed to read sensor data"];
        [self.statusLabel setTextColor:[NSColor systemOrangeColor]];
    } else {
        [self.angleLabel setStringValue:[NSString stringWithFormat:@"%.1f°", angle]];
        [self.angleLabel setTextColor:[NSColor systemBlueColor]];
        
        // Update current audio engine with new angle
        id currentEngine = [self currentAudioEngine];
        if (currentEngine) {
            // Handle TTS mode differently (needs velocity parameter)
            if (self.currentAudioMode == AudioModeTTS) {
                // Calculate velocity for TTS engine (it needs velocity to determine when to speak)
                static double lastAngle = 0.0;
                static double lastTime = 0.0;
                double currentTime = CACurrentMediaTime();
                double velocity = 0.0;

                if (lastTime > 0.0) {
                    double deltaTime = currentTime - lastTime;
                    double deltaAngle = fabs(angle - lastAngle);
                    if (deltaTime > 0.0) {
                        velocity = deltaAngle / deltaTime;
                    }
                }

                lastAngle = angle;
                lastTime = currentTime;

                TTSAudioEngine *ttsEngine = (TTSAudioEngine *)currentEngine;
                [ttsEngine updateWithLidAngle:angle velocity:velocity];

                // Update velocity display
                int roundedVelocity = (int)round(velocity);
                if (roundedVelocity < 100) {
                    [self.velocityLabel setStringValue:[NSString stringWithFormat:@"Velocity: %02d deg/s", roundedVelocity]];
                } else {
                    [self.velocityLabel setStringValue:[NSString stringWithFormat:@"Velocity: %d deg/s", roundedVelocity]];
                }
            } else {
                [currentEngine updateWithLidAngle:angle];

                // Update velocity display with leading zero and whole numbers
                double velocity = [currentEngine currentVelocity];
                int roundedVelocity = (int)round(velocity);
                if (roundedVelocity < 100) {
                    [self.velocityLabel setStringValue:[NSString stringWithFormat:@"Velocity: %02d deg/s", roundedVelocity]];
                } else {
                    [self.velocityLabel setStringValue:[NSString stringWithFormat:@"Velocity: %d deg/s", roundedVelocity]];
                }

                // Show audio parameters when running
                if ([currentEngine isEngineRunning]) {
                    if (self.currentAudioMode == AudioModeCreak) {
                        double gain = [currentEngine currentGain];
                        double rate = [currentEngine currentRate];
                        [self.audioStatusLabel setStringValue:[NSString stringWithFormat:@"Gain: %.2f, Rate: %.2f", gain, rate]];
                    } else if (self.currentAudioMode == AudioModeTheremin) {
                        double frequency = [currentEngine currentFrequency];
                        double volume = [currentEngine currentVolume];
                        [self.audioStatusLabel setStringValue:[NSString stringWithFormat:@"Freq: %.1f Hz, Vol: %.2f", frequency, volume]];
                    }
                }
            }
        }
        
        // Provide contextual status based on angle
        NSString *status;
        if (angle < 5.0) {
            status = @"Lid is closed";
        } else if (angle < 45.0) {
            status = @"Lid slightly open";
        } else if (angle < 90.0) {
            status = @"Lid partially open";
        } else if (angle < 120.0) {
            status = @"Lid mostly open";
        } else {
            status = @"Lid fully open";
        }
        
        [self.statusLabel setStringValue:status];
        [self.statusLabel setTextColor:[NSColor secondaryLabelColor]];
    }
}

@end
