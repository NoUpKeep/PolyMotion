# PolyMotion User Guide

![Language](https://img.shields.io/badge/language-QB64--PE-blue)
![Platform](https://img.shields.io/badge/platform-Windows%20%7C%20Linux%20%7C%20macOS-lightgrey)

16 Dec 2026

## Welcome

PolyMotion is a simple 3D animator for QB64 PE. You place shapes or models in a scene, set keyframes for where they are, how they're turned and how big they are, and PolyMotion fills in the frames between. You can play the animation back and export it as numbered PNG images, ready to turn into a video.

The built-in **Model Maker** lets you build your own models from basic shapes, such as a snowman from spheres, a cone and two cylinders, and reuse them in any scene.

This guide covers **PolyMotion v0.2**.

### What you need

- **QB64 Phoenix Edition 3.9 or newer.** PolyMotion uses its built-in file dialogs, input boxes, colour picker and image saving.
- The file `PolyMotion.bas`. It's a single file, with no other files needed to compile it.
- Optional: **ffmpeg**, a free tool for joining the exported PNG frames into an MP4 video.

### Getting started

1. Open `PolyMotion.bas` in QB64 PE.
2. Compile and run it (F5), or make an executable (F11).
3. PolyMotion opens with an empty scene. Click **Cube** on the toolbar to add your first object, and you're away.

The example model `snowman.obj` and its colour file `snowman.mtl` come with PolyMotion. Keep them together in the same folder.

## The screen

The PolyMotion window has five areas.

| **Area** | **Where** | **What it's for** |
| --- | --- | --- |
| Toolbar | Along the top | Files, adding shapes and models, Delete, Model Maker, Export PNGs |
| 3D view | Left, the big picture | Shows your scene. Click to select, drag to move, orbit with the right mouse button |
| Objects list | Top right | Every object in the scene, with its colour and how many keyframes it has |
| Properties panel | Right, under the list | Name, colour, position, turn and size of the selected object |
| Timeline | Along the bottom | Playback buttons, keyframe buttons, options, and the frame track |

Two things in the 3D view tell you what mode you're in:

- A **red frame** and the words **Auto Key** mean changes you make are saved as keyframes automatically (see Animating).
- A **green frame** and the words **MODEL MAKER** mean you're building a model, not working on the scene.

Messages about what just happened appear briefly at the bottom left of the 3D view.

## Getting around the 3D view

The camera always looks at a point in the middle of the scene. You can swing around it, slide it, and move closer or further away.

| **To do this** | **Do this** |
| --- | --- |
| Orbit (swing the camera round) | Drag with the **right** mouse button |
| Pan (slide the view) | Hold **Shift** and drag with the right mouse button |
| Zoom in and out | Mouse **wheel** over the view |
| Select an object | **Left-click** it. A yellow wireframe shows it's selected |
| Move an object across the floor | **Left-drag** it |
| Move an object up or down | Hold **Ctrl** and left-drag it |
| Pick the next object | Press **Tab** |

You can also select an object by clicking its name in the Objects list.

### The grid

The floor grid shows the ground (height 0). The **red** line runs along the X axis and the **blue** line along the Z axis, so you can always tell which way is which. Use the **Grid** button on the timeline to hide or show it. The grid also appears in exported frames when it's on, so turn it off if you want a clean background.

## Adding and changing objects

A scene can hold up to 24 objects. Each one can be a shape, a model you built in the Model Maker, or a model loaded from an `.obj` file.

### Shapes

Click a shape on the toolbar to add it: **Cube, Sphere, Cylinder, Cone, Torus, Pyramid** or **Wedge**. The wedge is a ramp: tall at the back and sloping down to nothing at the front.

New shapes are 2 units across and sit on the floor. Each new one is placed a little to the side of the last, so they don't end up inside each other.

### Loading OBJ models

**Load OBJ** brings in a model in the Wavefront `.obj` format, which almost every 3D program can save, including Blender.

- Models from other programs are centred and resized to fit the same 2-unit space as the shapes, so they never arrive tiny or enormous.
- If the `.obj` comes with a `.mtl` material file, PolyMotion reads its colours. Keep the two files in the same folder.
- Models saved from PolyMotion's own Model Maker keep their real size, sit on the floor, and can still be edited part by part.

### The properties panel

Select an object, and the panel on the right shows its settings.

- **Name**: click it to type a new name.
- **Colour**: click the swatch to pick a colour. A Model Maker model keeps the colours of its parts, so change those in the Model Maker.
- **Pos X, Y, Z**: where it is. Y is height above the floor.
- **Turn X, Y, Z**: how far it's turned around each axis, in degrees. Turn Y spins it like a record on a turntable.
- **Size X, Y, Z**: how big it is. 1 is normal size, 2 is double, 0.5 is half.

There are three ways to change a value:

1. Click **−** or **+** to nudge it (0.1 for position and size, 5 degrees for turns).
2. **Drag** sideways on the number. Hold **Shift** while dragging for fine control.
3. **Click** the number to type an exact value.

The button under the sizes switches between **Same size all ways**, where changing one size changes all three, and **Separate X/Y/Z**, where you can stretch a shape in one direction only. Use separate sizes to turn a cube into a plank or a wall.

### Deleting

Select an object and click **Delete**. PolyMotion asks before deleting, because the object's keyframes go with it.

### If a model looks odd

To stay quick, PolyMotion doesn't draw the back faces of objects (the **Cull** button on the timeline). Some models from other programs have faces pointing the wrong way, which makes them look inside out or full of holes. Click **Cull** to turn it off, and they'll draw properly.

## Animating

An animation is a run of frames, by default 121 of them (frames 0 to 120) played at 24 frames a second, about five seconds. You don't set every frame. You set **keyframes**, the moments that matter, and PolyMotion fills in the frames between.

### Setting keyframes with Auto Key

**Auto Key** is on when you start (the red frame around the view). With it on, animating takes three steps:

1. Go to a frame, select an object, and put it where it should be.
2. Go to a later frame.
3. Move, turn or resize the object again.

Each change is saved as a keyframe for that object on the current frame. Play it back, and the object moves smoothly from one keyframe to the next.

The keyframes of the selected object show as **yellow diamonds** on the timeline track. Keyframes of other objects show as small grey marks. When the current frame has a keyframe for the selected object, the panel says **Key on this frame**.

### Setting keyframes by hand

Click **Auto Key** to turn it off if you'd rather decide yourself when to keep a change. With it off:

- **Set Key** (or the **K** key) saves the selected object's current position, turn and size as a keyframe on this frame.
- A change you haven't keyed is lost when you move to another frame. PolyMotion reminds you about this.

**Del Key** removes the selected object's keyframe on the current frame, whichever mode you're in.

### How the in-between frames are worked out

- Between two keyframes, everything changes gradually from one to the next.
- **Ease** (on to begin with) makes movement start gently and slow down at the end, which looks more natural. Turn it off for steady, mechanical movement.
- Before an object's first keyframe it stays as it is in that keyframe, and after its last keyframe it stays as it is in the last one.
- An object with no keyframes doesn't move at all.
- Turns follow the numbers, so going from Turn Y 0 to 360 makes one full spin, and 0 to 720 makes two.

### Playing it back

| **Button** | **Key** | **What it does** |
| --- | --- | --- |
| **Play / Pause** | Space | Starts or stops playback |
| **\|\<** and **\>\|** | Home, End | Jumps to the first or last frame |
| **\<** and **\>** | Left, Right arrows | Steps back or forward one frame |
| The track |  | Click or drag on it to jump to any frame |

**Loop** (on to begin with) repeats the animation endlessly. With it off, playback stops at the last frame.

### Length and speed

- **Length** sets the number of the last frame, from 10 to 9999.
- **FPS** sets frames per second, from 1 to 60. The same animation at 12 FPS plays twice as slowly as at 24.

The current frame, length and speed are shown at the right of the timeline buttons.

## The Model Maker

The Model Maker builds your own models from shapes. A model can have up to 24 parts, each with its own position, turn, size and colour. When it's finished, it goes into your scene as a single object that you animate like any other.

### Opening it

Click **Model Maker** on the toolbar.

- If nothing is selected, or the selected object is an ordinary shape, you start a new, empty model.
- If the selected object is a model you made earlier, it opens ready to edit.

Your scene is put safely to one side while you work. The view gets a **green frame**, the toolbar changes, and the timeline is replaced by the model's name and some tips.

### Building a model

1. Click shapes on the toolbar to add parts. Each new part appears in the middle, sitting on the floor.
2. Select a part and use the panel to set its **position, turn, size and colour**, just as for objects in a scene. You can also left-drag parts in the view (Ctrl+drag for up and down).
3. Turn off **Same size all ways** to stretch shapes into planks, posts, walls and discs.
4. **Duplicate** copies the selected part and puts the copy a little to the right. It's handy for eyes, wheels, legs and fence posts.
5. **Delete** removes the selected part.
6. **Rename Model** (bottom left) gives the model its name.

The list on the right shows the parts. With more than 12, scroll it with the mouse wheel.

### The model's centre

The centre of the Model Maker floor, where the red and blue lines cross, becomes the model's **centre point**. When you animate the model in a scene, it turns around that point, and its position is measured from it.

- Build the model around the centre if you want it to spin on the spot.
- Keep the bottom of the model on the floor, and it will stand on the floor in your scene.

### Finishing

- **Done** puts the model into your scene, named after the model. If you were editing an existing model, it's updated in place, and its keyframes are kept.
- **Cancel** goes back to the scene without changes. If you've changed anything, PolyMotion asks first.

If the scene already has 24 objects, Done can't add another, so save the model first.

### Saving and opening models

- **Save Model** writes the model as an `.obj` file plus an `.mtl` file holding its colours. The file name becomes the model's name.
- **Open Model** opens a model saved by the Model Maker, ready to edit.
- In a scene, **Load OBJ** adds a saved model at its real size, and you can still select it and edit it in the Model Maker.

The saved `.obj` files also open in Blender and most other 3D programs, colours included.

Open Model only works with models made in the Model Maker, because it needs the list of parts that PolyMotion saves inside the file. Use Load OBJ for other models.

You don't need to save a model as a file to keep it in a scene. Scenes store their models inside the scene file.

## Saving and exporting

### Scenes

- **Save** stores the scene as a `.pmo` file. After the first save, Save keeps using the same file. Hold **Shift** while clicking Save to save under a new name.
- **Open** loads a saved scene.
- **New** starts an empty scene.

If you have unsaved changes, PolyMotion asks before New, Open or closing the window throws them away.

A scene file holds everything: objects, colours, keyframes, models built in the Model Maker, the camera, the length and speed, and the timeline options. Models loaded with **Load OBJ** from other programs are the one exception. The scene remembers where their `.obj` file is, so keep that file where it was. If it has moved, PolyMotion shows a cube in its place and tells you.

Scene files are plain text, so you can open one in Notepad to see what's in it.

### Exporting frames

**Export PNGs** saves every frame of the animation as a picture.

1. Click **Export PNGs** and choose a folder and a base name, such as `frame.png`.
2. PolyMotion saves `frame_0000.png`, `frame_0001.png` and so on, up to the last frame. A progress bar shows how far it's got, and **Esc** stops it.
3. A message then shows a ready-made ffmpeg command for turning the frames into a video.

The pictures are 800 × 540 pixels, the same as the 3D view. They show the scene as the camera sees it, without the selection wireframe, the Auto Key frame or the labels. The floor grid is included if it's switched on.

Tip: export into a new, empty folder, because a long animation makes a lot of files.

### Making a video with ffmpeg

[ffmpeg](https://ffmpeg.org) is a free command-line tool. Open a command prompt in the folder with your frames and run the command PolyMotion showed you. For frames called `frame_0000.png` and so on at 24 frames a second, that's:

```
ffmpeg -framerate 24 -i frame_%04d.png -pix_fmt yuv420p frame.mp4
```

The result is an MP4 that plays almost anywhere. Change `24` if your animation uses a different FPS setting.

## Tutorial: a spinning snowman

This tutorial builds a snowman in the Model Maker, then makes him glide across the scene while turning a full circle. It takes about ten minutes. The finished model is included as `snowman.obj` if you want to compare.

To set a value exactly, click the number in the panel and type it in.

### Part 1: build the snowman

1. Start PolyMotion and click **Model Maker**. Click **Rename Model** and call it `Snowman`.
2. **Body.** Click **Sphere**. Leave it where it is (Pos Y 1, size 1) and click the colour swatch to make it white.
3. **Middle.** Add another **Sphere**. Set **Pos Y** to `2.5` and **Size** to `0.7`, and make it white.
4. **Head.** Add a third **Sphere**. Set **Pos Y** to `3.6` and **Size** to `0.5`, and make it white.
5. **Nose.** Add a **Cone** and make it orange. Click **Same size all ways** so it changes to **Separate X/Y/Z**, then set:
    - Pos Y `3.6`, Pos Z `0.6`
    - Turn X `90`, which tips the cone over so it points forwards
    - Size X `0.1`, Size Y `0.3`, Size Z `0.1`
6. **First eye.** Add a small **Sphere** and make it black. Click the size button again to go back to **Same size all ways**, then set Pos X `-0.2`, Pos Y `3.75`, Pos Z `0.45` and Size `0.07`.
7. **Second eye.** With the eye selected, click **Duplicate**, then set the copy's **Pos X** to `0.2`.
8. **Hat brim.** Add a **Cylinder** and make it very dark grey. Switch to **Separate X/Y/Z** and set Pos Y `4.15`, Size X `0.55`, Size Y `0.05`, Size Z `0.55`.
9. **Hat top.** Add another **Cylinder** in the same colour. Set Pos Y `4.45`, Size X `0.35`, Size Y `0.3`, Size Z `0.35`.
10. Orbit around him with the right mouse button to check everything lines up. Then click **Save Model** if you'd like a copy to reuse, and **Done**.

The snowman is now in your scene as a single object called Snowman.

### Part 2: make him move

1. Check that **Auto Key** is on (the red frame around the view).
2. Make sure you're on frame 0 (press **Home**) and that the snowman is selected.
3. Set **Pos X** to `-4`. He moves to the left, and a keyframe appears at frame 0.
4. Press **End** to go to the last frame, frame 120.
5. Set **Pos X** to `4` and **Turn Y** to `360`. A second keyframe appears.
6. Press **Space** to play. He glides across the floor, turning a full circle on the way, then starts again.

### Part 3: try some changes

- Press **End**, set Turn Y to `720`, and play again: two spins.
- Turn **Ease** off and on to compare steady and smooth movement.
- Add a keyframe in the middle: go to frame 60, set Pos Y to `2`, and he hops halfway across.
- Click **Export PNGs** to save the frames, then use ffmpeg to make a video of it.

## Quick reference

### Mouse

| **Action** | **Result** |
| --- | --- |
| Left-click an object | Selects it |
| Left-drag an object | Moves it across the floor |
| Ctrl + left-drag | Moves it up or down |
| Right-drag | Orbits the camera |
| Shift + right-drag | Pans the camera |
| Wheel over the view | Zooms |
| Wheel over the list | Scrolls the list |
| Drag a number in the panel | Changes it (Shift for fine control) |
| Click a number in the panel | Type an exact value |
| Click or drag on the timeline track | Jumps to a frame |

### Keyboard

| **Key** | **Result** |
| --- | --- |
| Space | Play or pause |
| Left / Right arrows | Back or forward one frame |
| Home / End | First or last frame |
| K | Set a keyframe for the selected object |
| Tab | Select the next object or part |
| Shift + Save | Save the scene under a new name |

In the Model Maker, only Tab works, because there's no timeline.

### Files

| **File** | **What it is** |
| --- | --- |
| `.pmo` | A PolyMotion scene, plain text |
| `.obj` | A 3D model. Model Maker models also store their parts so they stay editable |
| `.mtl` | Colours for the `.obj` file with the same name |
| `name_0000.png`… | Exported animation frames |

### Limits

| **Item** | **Limit** |
| --- | --- |
| Objects in a scene | 24 |
| Parts in a model | 24 |
| Keyframes per object | 300 |
| Animation length | 9999 frames |
| Playback speed | 1 to 60 frames per second |
| Exported frame size | 800 × 540 pixels |
| Points and triangles, all models together | 150,000 each |

### Tips and troubleshooting

- **A loaded model looks inside out or has holes.** Click **Cull** to turn it off.
- **A change disappeared when I changed frame.** Auto Key was off, and the change wasn't keyed. Turn Auto Key on, or press **K** after each change.
- **An object won't move during playback.** It has no keyframes, or all its keyframes are the same. Look for its diamonds on the timeline.
- **A model's colour swatch says "set in the Model Maker".** Select it, open the Model Maker, and change the colours of its parts.
- **A big model loads slowly or gets cut short.** Very detailed models can hit the 150,000 limit. Use a simpler version, or reduce it in Blender first.
- **Playback looks jerky.** Big scenes take longer to draw. The exported frames are always smooth, so judge the final result from the video.
