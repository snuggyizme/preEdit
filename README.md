PreEdit is a silly little app for choosing what photos you want to keep from a batch of photos. It's a simpler version of a tiny part of the software 'Capture One'. I probably won't work on this much except fixing bugs/gripes that impact me, if you have a PR or issue then I mean sure :P But I have no reason to work on it on my own ideas atm - I have no thoughts.

Click 'New session' and select the directory you wish to go through. At the end of the process, your exported files are cloned from the source to `Pictures/PreEdit/export/<projectName>`.

When you load a new session, you get a slideshow of all the images presented to you. There are buttons and hotkeys available to select how the photo is handled when you press 'Export and Reduce':\
(Q) Keep - nothing happens to the photo. It stays in the slideshow when you press Export and Reduce so you can come back and choose what to do with it.\
(A) Delete Src - the photo is deleted from the session memory and also permanently deleted from where it originated.\
(S) Delete - the photo is only deleted from the session memory.\
(D) Export - the photo is deleted from the session memory and a copy of it is exported.\
(F) Export & Delete Src - the photo is deleted from the memory session and also permanently deleted from where it originated. A copy of it is exported.

Each photo in the slideshow has a 'group' field you can access by clicking on it or by pressing (R) and then (ENTER). The group of a photo determines where it ends up when exported. If the group field is blank, the photo will be exported to `Pictures/PreEdit/export/<projectName>`, however if it has a group it will be exported to `Pictures/PreEdit/export/<projectName>/<groupName>`. For example, you could have taken several photos of a boat and several photos of a cat. You could use the groups 'Boat' and 'Cat' and get a folder for each. Don't want to keep typing the group name in every time? Use (W) and (E) to cycle through all other groups in the project.

PreEdit doesn't store anything locally - unless you press Export and Reduce, nothing will happen to your computer if you're just going through the slideshow and you close it, it crashes, etc. Be wary when using Delete Src and Export & Delete Src - I'm a hobbyist programmer. Do. Not. Trust. My. Skills.

Okay bye!
And btw the little guy in the corner is named Esdee :3 He's an SD card (or maybe just the slot?). Don't judge my 1AM thought process, idk why I thought a rectangle was the way to represent that
