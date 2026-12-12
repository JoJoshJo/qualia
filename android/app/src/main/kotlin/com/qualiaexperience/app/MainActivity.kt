package com.qualiaexperience.app

import com.ryanheise.audioservice.AudioServiceActivity

// AudioServiceActivity shares one Flutter engine with the background
// audio service (lock screen / notification controls).
class MainActivity : AudioServiceActivity()
