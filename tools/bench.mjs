import fs from 'fs';
const src=fs.readFileSync('src/song.js','utf8')+fs.readFileSync('src/synth.js','utf8');
const f=new Function(src+';return synth(songEvents())');
let t=Date.now(); f(); console.log('ms',Date.now()-t);
