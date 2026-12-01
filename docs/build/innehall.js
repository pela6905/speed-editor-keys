// Everything the manual says, written once. The web page and the Word file are both built from here.

// Plain-language explanation for every function in the app's list, keyed by its id in the code.
// The build stops if a function has no explanation here.
const forklaring = {
  // Edit
  blade: 'Splits the clip where the playhead is, on the selected tracks. The scissors of Resolve.',
  rippleDelete: 'Removes the selected clip and closes the gap so nothing is left empty.',
  rippleCut: 'Cuts out the selected clip (it goes to the clipboard so you can paste it elsewhere) and closes the gap.',
  deleteSelected: 'Removes the selected clip but leaves an empty gap where it was.',
  insert: 'Inserts the clip from the source viewer at the playhead. Everything after it moves right.',
  overwrite: 'Puts the clip from the source viewer at the playhead and overwrites what was there.',
  replace: 'Replaces the clip under the playhead with the clip in the source viewer, keeping its length.',
  placeOnTop: 'Puts the clip from the source viewer on an empty track above, at the playhead.',
  rippleOverwrite: 'Replaces the clip under the playhead and adjusts the timeline to the new length.',
  append: 'Adds the clip from the source viewer to the end of the timeline.',
  addTransition: 'Adds Resolve\'s standard transition (usually a cross dissolve) at the nearest edit.',
  swapLeft: 'Swaps the selected clip with the clip on its left.',
  swapRight: 'Swaps the selected clip with the clip on its right.',
  freezeFrame: 'Turns the selected clip into a still of the frame where it starts.',
  undo: 'Undoes the last thing you did. Press several times to go further back.',
  redo: 'Redoes what you just undid.',
  // Trim
  trimStart: 'Shortens the clip under the playhead so that it starts at the playhead.',
  trimEnd: 'Shortens the clip under the playhead so that it ends at the playhead.',
  rippleStartToPlayhead: 'Trims the start of the clip to the playhead and closes the gap.',
  rippleEndToPlayhead: 'Trims the end of the clip to the playhead and closes the gap.',
  selectRippleIn: 'Selects the start of the nearest clip. Hold the key and turn the wheel to move the start one frame at a time.',
  selectRippleOut: 'Selects the end of the nearest clip. Hold the key and turn the wheel to move the end one frame at a time.',
  selectRoll: 'Selects the edit between two clips. Hold the key and turn the wheel: the edit moves, one clip gets longer and the other shorter.',
  selectSlip: 'Selects the nearest clip for slip. Hold the key and turn the wheel: the clip shows another part of its source but stays in place.',
  selectSlide: 'Selects the nearest clip for slide. Hold the key and turn the wheel: the clip moves and its neighbours get longer or shorter.',
  nudgeLeft: 'Moves the selection (clip or edit) one frame left.',
  nudgeRight: 'Moves the selection (clip or edit) one frame right.',
  normalMode: 'Switches to the selection tool, the arrow. The normal mode.',
  trimMode: 'Switches to the trim tool, where the rest of the timeline follows when you change a length.',
  bladeMode: 'Switches to the blade tool, so a mouse click splits a clip.',
  // Mark
  markIn: 'Sets an in point at the playhead. Used to choose part of a clip or the timeline.',
  markOut: 'Sets an out point at the playhead.',
  clearInOut: 'Removes both the in and the out point.',
  addMarker: 'Puts a blue marker (a small flag) at the playhead. Good for remembering a spot.',
  addMarkerRed: 'Puts a red marker at the playhead.',
  deleteMarker: 'Removes the marker at the playhead.',
  selectAll: 'Selects everything in the timeline.',
  deselectAll: 'Deselects everything.',
  linkedSelection: 'Turns linked selection on or off. When on, the audio follows when you select the video.',
  videoOnly: 'Turns all audio tracks off (or on again) as targets for edits, so only the picture is edited in from the source viewer. Press again to include audio.',
  audioOnly: 'Turns all video tracks off (or on again) as targets for edits, so only the sound is edited in from the source viewer. Press again to include video.',
  // Playback
  playStop: 'Starts playback, or stops it if it is already playing. Same as the space bar.',
  stop: 'Stops playback.',
  playReverse: 'Plays backwards.',
  playAround: 'Plays a little before and after the playhead, so you see how an edit looks.',
  frameBack: 'Moves the playhead one frame back. Same as the left arrow.',
  frameForward: 'Moves the playhead one frame forward. Same as the right arrow.',
  previousEdit: 'Jumps to the previous edit. Same as the up arrow.',
  nextEdit: 'Jumps to the next edit. Same as the down arrow.',
  escape: 'Like the Esc key: cancels what is going on, for example a selection.',
  // Pages
  pageMedia: 'Opens the Media page, where you bring in footage.',
  pageCut: 'Opens the Cut page, the quick editing page.',
  pageEdit: 'Opens the Edit page, where you edit with the full timeline.',
  pageFusion: 'Opens the Fusion page for effects and graphics.',
  pageColor: 'Opens the Color page for colour correction.',
  pageFairlight: 'Opens the Fairlight page for audio.',
  pageDeliver: 'Opens the Deliver page, where you export the finished film.',
  // View
  cinemaViewer: 'Shows the picture full screen. Press again, or Esc, to go back.',
  sourceTimelineViewer: 'Switches the viewer between the source clip and the timeline.',
  sourceClipTape: 'Switches the source viewer between a single clip and all clips in a row (source tape).',
  snapping: 'Turns on or off that clips snap to each other and to the playhead when you drag them.',
  zoomFit: 'Zooms the timeline so the whole film fits.',
  zoomIn: 'Zooms the timeline in.',
  zoomOut: 'Zooms the timeline out.',
  matchFrame: 'Opens the original clip in the source viewer on the same frame as in the timeline.',
  // Wheel
  wheelJog: 'The wheel moves the playhead frame by frame. For precise work.',
  wheelShuttle: 'The wheel shuttles. Turn a little for slow, more for faster (up to 16 times). Let it return to the middle to stop.',
  wheelScroll: 'The wheel jumps one second at a time. For getting through a long film quickly.',
};

// Keys that have no function by default, and why.
const resolveEgen = 'Resolve\'s own key. The app leaves it alone, so Resolve does what it always does.';
const friKnapp = {
  closeUp: 'Resolve does Close Up itself (tested 2026-12-01: it puts a clip on track 2). The app leaves it alone.',
  transitionDuration: 'Resolve\'s own. Resolve changes the transition length itself on the Cut page.',
  cut: 'Resolve\'s own. Tested: it changes the timeline on the Edit page.',
  smoothCut: 'Resolve\'s own. Smooth Cut is a button on the Cut page.',
  syncBin: 'Resolve\'s own. Tested: it toggles Sync Bin on the Cut page.',
  liveOverwrite: 'Resolve\'s own. Live overwrite is a button on the Cut page.',
};

// How the keys sit on the device, row by row (used for the picture).
const layout = {
  vanster: [
    ['smartInsert', 'append', 'rippleOverwrite'],
    ['closeUp', 'placeOnTop', 'sourceOverwrite'],
    ['markIn', 'markOut'],
    ['trimIn', 'trimOut', 'roll'],
    ['slipSource', 'slipDestination', 'transitionDuration'],
    ['cut', 'dissolve', 'smoothCut'],
  ],
  mitten: [
    ['escape', 'syncBin', 'audioLevel', 'fullView'],
    ['transition', 'split', 'snap', 'rippleDelete'],
    ['cam7', 'cam8', 'cam9', 'liveOverwrite'],
    ['cam4', 'cam5', 'cam6', 'videoOnly'],
    ['cam1', 'cam2', 'cam3', 'audioOnly'],
    ['stopPlay'],
  ],
  hoger: [['source', 'timeline'], ['shuttle', 'jog', 'scroll']],
};

const felsokning = [
  ['The icon is a warning triangle and it says "Resolve has the Speed Editor"',
   'Resolve started before the app, or the cable was plugged in while Resolve was running. Resolve then locks the device.',
   'Click the icon and choose "Take back Speed Editor (restarts Resolve)". Resolve asks you to save first.'],
  ['The keys do nothing in Resolve',
   'Resolve is not in front, or the app lacks the Accessibility permission.',
   'Click in the Resolve window. If that does not help: System Settings › Privacy & Security › Accessibility, turn on Speed Editor Keys.'],
  ['The status line says "is not available right now"',
   'The function is greyed out in Resolve\'s menu at that moment, for example ripple delete with no clip selected.',
   'Do what the function needs first: select a clip, or put the playhead in a clip.'],
  ['The icon is an empty dial and it says "Looking for the Speed Editor"',
   'No Speed Editor is found: the cable is out and Bluetooth is off or too far away.',
   'Plug in the cable, or switch on the Speed Editor and check Bluetooth.'],
  ['"The Speed Editor does not answer the handshake"',
   'The device does not answer the login. Happens briefly after switching to Bluetooth.',
   'Wait, the app tries again every second. If that does not help: unplug and replug the cable.'],
  ['The wheel is too fast or too slow',
   'The wheel is Resolve\'s own. If you gave a key a wheel mode, the app drives the wheel as well.',
   'Remove the wheel mode from that key (No function). If you still want the app\'s wheel: drag the "Wheel speed in JOG" slider in the window.'],
  ['After quitting the app the Speed Editor is dead in Resolve',
   'Resolve only picks up the Speed Editor when it is plugged in or when Resolve starts.',
   'Quit with "Quit and restart Resolve", or unplug and replug the Speed Editor (or turn Bluetooth off and on).'],
  ['After restarting the Mac the keys do not work',
   'Resolve started before the app, or "Open at login" is off.',
   'Tick "Open at login" in the icon menu. Use "Take back Speed Editor" this time.'],
  ['The keys work in Resolve but not in other apps',
   'That is by design. The app only controls Resolve.',
   'Nothing to do.'],
  ['The window says "Missing in your Resolve: …"',
   'A new Resolve version renamed a menu item, or Resolve is not set to English.',
   'Set Resolve\'s interface language to English in Resolve\'s preferences, or pick another function for that key.'],
];

module.exports = { forklaring, friKnapp, resolveEgen, layout, felsokning };
