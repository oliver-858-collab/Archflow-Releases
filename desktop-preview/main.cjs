/* Generic standalone desktop distribution shell, independent of private Archflow source. */
const {app, BrowserWindow, dialog, session, Menu} = require('electron');
const http = require('node:http');
const fs = require('node:fs');
const path = require('node:path');
const PORT = 5198;
const ORIGIN = 'http://127.0.0.1:' + PORT;
const WEB = path.resolve(process.resourcesPath,'web');
const NODE = path.resolve(process.resourcesPath,'node','bin','node');
const BRIDGE = path.resolve(process.resourcesPath,'desktop-bridge.mjs');
const MIME = {'.html':'text/html;charset=utf-8','.js':'text/javascript','.mjs':'text/javascript','.wasm':'application/wasm','.json':'application/json','.css':'text/css','.svg':'image/svg+xml','.png':'image/png','.jpg':'image/jpeg','.jpeg':'image/jpeg','.webp':'image/webp','.woff2':'font/woff2','.woff':'font/woff','.ico':'image/x-icon','.glb':'model/gltf-binary','.bin':'application/octet-stream'};
let server, window;
app.commandLine.appendSwitch('disable-background-networking');
app.commandLine.appendSwitch('disable-component-update');
app.commandLine.appendSwitch('disable-sync');
app.commandLine.appendSwitch('no-first-run');
function local(url) {
  try {
    const u = new URL(url);
    return ((u.protocol==='http:' || u.protocol==='ws:') && u.hostname==='127.0.0.1') || u.protocol==='blob:' || u.protocol==='data:';
  } catch {return false;}
}
function listen() {
  return new Promise((resolve,reject)=>{
    server=http.createServer((request,response)=>{
      if(request.headers.host!=='127.0.0.1:'+PORT || !['GET','HEAD'].includes(request.method)) {
        response.writeHead(403); return response.end();
      }
      try {
        const pathname=decodeURIComponent(new URL(request.url,ORIGIN).pathname);
        // Only serve the actual public compiled runtime; no filesystem API.
        const relative=pathname.replace(/^\/+/,'') || 'index.html';
        let filename=path.resolve(WEB,relative);
        const within=path.relative(WEB,filename);
        if(within.startsWith('..') || path.isAbsolute(within)) {response.writeHead(403);return response.end();}
        if(fs.existsSync(filename)&&fs.statSync(filename).isDirectory()) filename=path.join(filename,'index.html');
        if(!fs.existsSync(filename)||!fs.statSync(filename).isFile()){response.writeHead(404);return response.end();}
        response.setHeader('Content-Type',MIME[path.extname(filename).toLowerCase()]||'application/octet-stream');
        response.setHeader('Content-Length',fs.statSync(filename).size);
        response.setHeader('Cache-Control','no-cache');
        response.setHeader('X-Content-Type-Options','nosniff');
        response.setHeader('Referrer-Policy','no-referrer');
        response.setHeader('Content-Security-Policy',"connect-src 'self' http://127.0.0.1:* ws://127.0.0.1:*; img-src 'self' blob: data:; object-src 'none'; frame-src 'none'; form-action 'none'; base-uri 'self'");
        if(request.method==='HEAD') return response.end();
        const read=fs.createReadStream(filename);read.on('error',()=>response.destroy());read.pipe(response);
      } catch {response.writeHead(400);response.end();}
    });
    server.on('error',reject);
    server.listen(PORT,'127.0.0.1',resolve);
  });
}
function createWindow(){
  window=new BrowserWindow({
    width:1440,height:900,minWidth:1000,minHeight:640,title:'Archflow '+app.getVersion()+' · Offline Preview',
    autoHideMenuBar:true,show:false,backgroundColor:'#f6f3ec',
    webPreferences:{sandbox:true,contextIsolation:true,nodeIntegration:false,webSecurity:true,webviewTag:false}
  });
  window.webContents.setWindowOpenHandler(()=>({action:'deny'}));
  window.webContents.on('will-navigate',(event,url)=>{if(new URL(url).origin!==ORIGIN)event.preventDefault();});
  window.once('ready-to-show',()=>window.show());
  window.on('closed',()=>window=null);
  void window.loadURL(ORIGIN);
}
if(!app.requestSingleInstanceLock()) app.quit();
else {
  app.on('second-instance',()=>{if(window){if(window.isMinimized())window.restore();window.focus();}});
  app.whenReady().then(async()=>{
    // Offline edition: block external renderer traffic, but explicit local paired MCP remains supported.
    session.defaultSession.webRequest.onBeforeRequest((details,callback)=>callback({cancel:!local(details.url)}));
    // Only trusted packaged app file picker permissions; deny all others.
    const fromApp=(contents,origin)=>{
      // Electron 45's file-handle permission checks are origin-scoped and
      // can legitimately provide null WebContents. The single app's window
      // must still be on its exact offline origin; a supplied different
      // WebContents, missing origin, or any remote origin is always denied.
      try { return !!window && !window.isDestroyed() &&
        (contents==null || contents===window.webContents) &&
        new URL(window.webContents.getURL()).origin===ORIGIN &&
        new URL(origin).origin===ORIGIN; } catch { return false; }
    };
    session.defaultSession.setPermissionRequestHandler((contents,permission,callback,details)=>{
      callback(permission==='fileSystem' && fromApp(contents,details?.requestingUrl) &&
        details?.isDirectory!==true && ['readable','writable'].includes(details?.fileAccessType));
    });
    session.defaultSession.setPermissionCheckHandler((contents,permission,origin,details)=>{
      const allow=permission==='fileSystem' && fromApp(contents,origin) && details?.isDirectory!==true;
      if(process.env.ARCHFLOW_QA_FILE_PERMISSION==='1' && permission==='fileSystem') console.info('File-system check', {allow, hasContents:contents!=null, localOrigin:origin===ORIGIN, directory:details?.isDirectory});
      return allow;
    });
    if(process.platform==='darwin') Menu.setApplicationMenu(Menu.buildFromTemplate([{label:'Archflow',submenu:[{role:'about'},{type:'separator'},{role:'hide'},{role:'hideOthers'},{role:'quit'}]},{label:'Edit',submenu:[{role:'undo'},{role:'redo'},{type:'separator'},{role:'cut'},{role:'copy'},{role:'paste'},{role:'selectAll'}]}]));
    else Menu.setApplicationMenu(Menu.buildFromTemplate([{label:'Archflow',submenu:[{role:'about'},{role:'quit'}]},{label:'Help',submenu:[{label:'Local AI bridge setup (optional)',click:()=>dialog.showMessageBox(window,{type:'info',title:'Optional local AI bridge',message:'Archflow includes its own Node.js runtime. No npm, Codex, or separate Node installation is required.',detail:'Configure any compatible local MCP client using archflow-mcp (no arguments). If your system already uses that name, use the installed helper at '+path.join(path.dirname(process.resourcesPath),'archflow-mcp')+'. Then pair from AI Connect. The browser-oriented Download AI bridge instructions are unnecessary on this desktop package. No AI client is required for drawing or modelling.'})}]}]));
    try {
      for(const entry of [path.join(WEB,'index.html'),path.join(WEB,'desktop-runtime-manifest.json'),NODE,BRIDGE]){
        if(!fs.statSync(entry).isFile())throw new Error('Missing installed file: '+entry);
      }
      await listen();
    } catch(err){
      dialog.showErrorBox('Archflow could not start', err.code==='EADDRINUSE'
        ? 'Another process is using the local Archflow port 5198. Close the other application and start Archflow again.'
        : 'The installed Archflow runtime could not start. Reinstall the official Linux package. '+String(err.message));
      app.quit();return;
    }
    createWindow();
    app.on('activate',()=>{if(!window)createWindow();});
  });
  app.on('window-all-closed',()=>{if(process.platform!=='darwin')app.quit();});
  app.on('before-quit',()=>server?.close());
}

