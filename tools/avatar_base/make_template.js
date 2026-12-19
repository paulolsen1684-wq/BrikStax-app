// Blank mannequin to hand to an image AI as a reference (48x80 at 16x).
//   node make_template.js <out.png>
const fs = require('fs'); const b = require('./avatar_base.js');
const im = b.render({ torso: { color: '#D8DCE2', neck: 'crew' }, legs: { color: '#B9C0CA', shoe: '#8E97A5' }, head: { bald: true } });
fs.writeFileSync(process.argv[2], b.sheet([im], 1, 16, [255, 255, 255]));
