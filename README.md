
# MultiVNC

[![CI](https://github.com/bk138/multivnc/actions/workflows/ci.yml/badge.svg)](https://github.com/bk138/multivnc/actions/workflows/ci.yml)
[![Help making this possible](https://img.shields.io/badge/liberapay-donate-yellow.png)](https://liberapay.com/bk138/donate)
[![Become a patron](https://img.shields.io/badge/patreon-donate-yellow.svg)](https://www.patreon.com/bk138)
[![Donate](https://img.shields.io/badge/paypal-donate-yellow.png)](https://www.paypal.com/donate/?hosted_button_id=HKRTWKNKBKPKN)
[![Gitter](https://badges.gitter.im/multivnc/community.svg)](https://gitter.im/multivnc/community?utm_source=badge&utm_medium=badge&utm_campaign=pr-badge)

![MultiVNC logo](src/gui/res/net.christianbeier.MultiVNC.svg)

MultiVNC is a cross-platform SSH-enabled VNC viewer based on
[LibVNCClient](https://github.com/LibVNC/libvncserver). The desktop version
uses [wxWidgets](https://www.wxwidgets.org/) and runs on Unix, Mac OS X and
Windows. There also is an [Android version](/android/).

The roadmap for future developments regarding the project can be found
[here](https://github.com/bk138/multivnc/projects).

## Features

* Support for most VNC encodings including Tight.
* TLS support, i.e. AnonTLS and VeNCrypt, including support for self-signed certificates.
* Support for SSH-Tunnelling with password- and privkey-based authentication.
* Unicode copy & paste to and from the VNC server.
* Discovery of VNC servers advertising themselves via ZeroConf.
* Bookmarking of connections.
* UltraVNC Repeater support.
* Supports server framebuffer resize.
* Experimental support for MulticastVNC.

### Desktop-only Features

* Several connections with one viewer using tabs.
* Splitting and tiling of tabs to arrange several connections in a grid layout.
* Listen mode (Reverse VNC). Via tabs it's possible to listen 
  for and serve multiple incoming connections.
* Record and replay of user input macros.
* Multi-sync input where input to one connection is replicated to others.
* Under X11, seamless control of the remote side by moving pointer over the
  (default upper) screen edge. Borrows heavily from x2vnc by
  Fredrik Hübinette <hubbe@hubbe.net>, which in turn was based on
  ideas from x2x and code from vncviewer.
* Simple, loggable statistics.  

### Android-only Features

* Import and export of saved connections.
* Virtual mouse button controls with haptic feedback.
* Two-finger swipe gesture recognition.
* A super fast touchpad mode for local use.
* Hardware-accelerated OpenGL drawing and zooming.


## How to get it

### MultiVNC for Desktop

[<img src="https://flathub.org/api/badge?svg" height="60" />](https://flathub.org/apps/details/net.christianbeier.MultiVNC)
[<img src="https://upload.wikimedia.org/wikipedia/commons/thumb/3/3c/Download_on_the_App_Store_Badge.svg/330px-Download_on_the_App_Store_Badge.svg.png" height="60" />](https://apps.apple.com/us/app/multivnc/id6738012997)

To get bleeding-edge packages built from the master development branch, navigate to
[the list of CI runs](https://github.com/bk138/multivnc/actions/workflows/ci.yml),
select the last successful one and download the wanted artifact.

### MultiVNC for Android
[<img src="https://fdroid.gitlab.io/artwork/badge/get-it-on.png"
     alt="Get it on F-Droid"
     height="80">](https://f-droid.org/packages/com.coboltforge.dontmind.multivnc/)
[<img src="https://play.google.com/intl/en_us/badges/images/generic/en-play-badge.png"
     alt="Get it on Google Play"
     height="80">](https://play.google.com/store/apps/details?id=com.coboltforge.dontmind.multivnc)

## How to build

### MultiVNC for Desktop

After cloning the repo, do

```
   git submodule update --init
```
Depending on which OS you are on, you end up with a debug version packaged
as a .deb, .dmg or .exe you can install:

#### Linux

```
   mkdir build
   cd build
   cmake .. -DCMAKE_BUILD_TYPE=Debug
   cmake --build .
   cpack
```

#### MacOS/Windows

```
   conan install . --output-folder=build --build=missing -s build_type=Debug
   cd build
   cmake .. -DCMAKE_TOOLCHAIN_FILE="conan_toolchain.cmake" -DCMAKE_BUILD_TYPE=Debug
   cmake --build .
   cpack
```

### MultiVNC for Android

See the [Android version's README](android/README.md).


## MulticastVNC notes

You can get a modified libvncserver/libvncclient at
https://github.com/LibVNC/libvncserver/tree/multicastvnc -
this is the same library that MultiVNC uses internally.


## Known Issues

* When connecting to very old VNC servers (e.g. TightVNC 1.3.x for Windows),
  enabling the statistics display can cause screen updates to get lost,
  leaving the remote screen partially stale. Disable statistics when
  connecting to such servers.
