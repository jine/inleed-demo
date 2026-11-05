// dev helper: render the song to a WAV for listening
import fs from 'fs'; import vm from 'vm';
const src=fs.readFileSync('src/song.js','utf8')+fs.readFileSync('src/synth.js','utf8');
let t=Date.now(); const ev=new Function(src+';return songEvents()')(); const [L,R]=new Function(src+';return synth')()(ev);
console.log('events',ev.length,'render ms',Date.now()-t);
let pk=0; for(let i=0;i<L.length;i++) pk=Math.max(pk,Math.abs(L[i]),Math.abs(R[i])); console.log('peak',pk);
const n=L.length, b=Buffer.alloc(44+n*4);
b.write('RIFF',0);b.writeUInt32LE(36+n*4,4);b.write('WAVEfmt ',8);b.writeUInt32LE(16,16);b.writeUInt16LE(1,20);b.writeUInt16LE(2,22);
b.writeUInt32LE(44100,24);b.writeUInt32LE(44100*4,28);b.writeUInt16LE(4,32);b.writeUInt16LE(16,34);b.write('data',36);b.writeUInt32LE(n*4,40);
for(let i=0;i<n;i++){b.writeInt16LE(Math.round(L[i]*32767),44+i*4);b.writeInt16LE(Math.round(R[i]*32767),46+i*4);}
fs.writeFileSync('dist/inleed.wav',b);
