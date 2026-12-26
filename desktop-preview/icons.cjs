const fs=require('node:fs'),path=require('node:path');
const icons=require('./icons.json');fs.mkdirSync(path.join(__dirname,'icons'),{recursive:true});
for(const [name,data] of Object.entries(icons))fs.writeFileSync(path.join(__dirname,'icons',name),Buffer.from(data,'base64'));
