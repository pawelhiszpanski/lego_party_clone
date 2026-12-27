let activity = null;
let sessionCard = null;

function openActivity(name) {
  if (activity || joinPending || myId >= 0 || resumeToken) return false;
  activity = {name, abort: new AbortController()};
  document.getElementById('screen-join').classList.remove('active');
  document.getElementById(`screen-${name}`).classList.add('active');
  return true;
}

function closeActivity() {
  if (!activity) return;
  activity.abort.abort();
  document.getElementById(`screen-${activity.name}`).classList.remove('active');
  document.getElementById('screen-join').classList.add('active');
  document.getElementById('btn-watch').focus();
  activity = null;
}

function rememberSession(match) {
  if (!match.completed || !match.standings?.length) return;
  sessionCard = {completed: match.completed, total: match.total, standings: match.standings};
}

function downloadSessionCard() {
  if (!sessionCard) return;
  const {completed, total, standings} = sessionCard;
  const canvas = document.createElement('canvas');
  canvas.width = 900;
  canvas.height = 242 + standings.length * 82;
  const ctx = canvas.getContext('2d');
  ctx.fillStyle = '#090e2e';
  ctx.fillRect(0, 0, canvas.width, canvas.height);
  ctx.fillStyle = '#ffd06a';
  ctx.font = 'bold 24px sans-serif';
  ctx.fillText('COSMIC PARTY', 55, 62);
  ctx.fillStyle = '#fff6df';
  ctx.font = 'bold 54px sans-serif';
  ctx.fillText(localize('Final standings'), 55, 129);
  ctx.font = '28px sans-serif';
  ctx.fillText(wording(`${completed} of ${total} rounds played`, `Rozegrane rundy ${completed}/${total}`), 55, 177);
  for (const [index, player] of standings.entries()) {
    const y = 211 + index * 82;
    ctx.fillStyle = '#18254b';
    ctx.fillRect(55, y, 790, 66);
    ctx.fillStyle = COLOR_CSS[player.color] ?? '#fff6df';
    ctx.fillRect(55, y, 6, 66);
    ctx.font = 'bold 30px sans-serif';
    ctx.fillStyle = '#fff6df';
    ctx.fillText(`${player.rank}. ${player.name}`, 80, y + 44, 590);
    ctx.textAlign = 'right';
    ctx.fillText(`${player.points} ${wording("pt","pkt")}`, 815, y + 44);
    ctx.textAlign = 'left';
  }
  const link = document.createElement('a');
  link.download = 'cosmic-party-results.png';
  link.href = canvas.toDataURL('image/png');
  link.click();
}

function arenaBackground(canvas, color) {
  const ctx = canvas.getContext('2d');
  ctx.fillStyle = color;
  ctx.fillRect(0, 0, canvas.width, canvas.height);
  return ctx;
}

function arenaDot(ctx, x, y, radius, color) {
  ctx.fillStyle = color;
  ctx.beginPath();
  ctx.arc(x, y, radius, 0, 2 * Math.PI);
  ctx.fill();
}

function drawCoins(ctx, coins) {
  for (const coin of coins) {
    arenaDot(ctx, coin.x, coin.y, 15, '#ffd06a');
    arenaDot(ctx, coin.x - 3, coin.y - 3, 5, '#fff0bd');
  }
}

async function startWatching() {
  const pin = document.getElementById('room-pin-input').value.trim();
  if (!/^\d{4}$/.test(pin)) {
    setStatus('Enter the 4-digit PIN shown on screen', 'err');
    return;
  }
  if (!openActivity('spectator')) return;
  const {signal} = activity.abort;
  const phase = document.getElementById('spectator-phase');
  const summary = document.getElementById('spectator-summary');
  const board = document.getElementById('spectator-board');
  const standings = document.getElementById('spectator-standings');
  let standingsKey;
  sessionCard = null;
  document.getElementById('spectator-card').hidden = true;
  phase.textContent = localize('Connecting to the room…');
  summary.textContent = '';
  board.hidden = true;
  standings.replaceChildren();

  async function poll() {
    try {
      const response = await fetch(`/spectate?pin=${pin}`, {signal, cache: 'no-store'});
      if (signal.aborted) return;
      if (response.status === 403) {
        closeActivity();
        setStatus('Wrong PIN', 'err');
        return;
      }
      if (!response.ok) throw new Error('Room unavailable');
      const state = await response.json();
      if (signal.aborted) return;
      const {match, players} = state;
      phase.textContent = localize(BN_TXT[state.phase]);
      summary.textContent = state.practice ? localize('PRACTICE')+' · '+players.filter(p=>p.ready).length+'/'+players.length : spectatorSummary(state);
      board.hidden = ![PHASE.COINS, PHASE.PONG, PHASE.BOMB, PHASE.FLOOR, PHASE.SUMO, PHASE.RUSH, PHASE.RACE, PHASE.BLASTER, PHASE.TRAILS, PHASE.TOWER, PHASE.RUN, PHASE.PIXEL, PHASE.ICE, PHASE.CROWN, PHASE.LAVA, PHASE.ROCKET, PHASE.SHOP, PHASE.RESCUE, PHASE.ALIEN, PHASE.STACK].includes(state.phase);
      if (!board.hidden) drawSpectatorArena(board, state);
      const rows = state.phase === PHASE.LOBBY || state.practice ? players : match.standings;
      const labels = rows.map(player => player.rank
        ? `${player.rank}. ${player.name} · ${player.points} ${wording("pt","pkt")}` : player.name);
      const key = JSON.stringify(labels);
      if (key !== standingsKey) {
        standingsKey = key;
        standings.replaceChildren(...labels.map(label => {
          const row = document.createElement('li');
          row.textContent = label;
          return row;
        }));
      }
      if (state.phase === PHASE.PODIUM) rememberSession(match);
      document.getElementById('spectator-card').hidden = !sessionCard;
    } catch (error) {
      if (signal.aborted) return;
      phase.textContent = localize('Waiting for the room…');
      summary.textContent = '';
      board.hidden = true;
      standings.replaceChildren();
      standingsKey = null;
    }
    if (!signal.aborted) setTimeout(poll, 250);
  }
  await poll();
}

function spectatorSummary({phase, match, players, time_left, vote_left, pong, bomb, floor, sumo, race, result_seconds, flight_ticks, countdown_ticks}) {
  if (phase === PHASE.LOBBY) return wording(`${players.length}/4 players`, `Gracze ${players.length}/4`);
  if (phase === PHASE.PODIUM) return wording(`${match.completed} of ${match.total} rounds played`, `Rozegrane rundy ${match.completed}/${match.total}`);
  const round = wording(`Round ${match.round}/${match.total}`, `Runda ${match.round}/${match.total}`);
  if (flight_ticks) return round;
  if (countdown_ticks > 0) return wording(`${round} · Starts in ${Math.ceil(countdown_ticks / 60)}`, `${round} · Start za ${Math.ceil(countdown_ticks / 60)}`);
  if (phase === PHASE.ENDED && result_seconds) {
    const next = match.completed === match.total ? 'Podium' : localize('Next round');
    return wording(`${round} · ${next} in ${result_seconds}s`, `${round} · ${next} za ${result_seconds} s`);
  }
  if (phase === PHASE.CROWN) return [round,...players.map(p=>p.name+' '+(p.score/60).toFixed(1)+' s')].join(' · ');
  if (phase === PHASE.ALIEN || phase === PHASE.RESCUE || phase === PHASE.SHOP || phase === PHASE.STACK || phase === PHASE.ROCKET) return [round,...players.map(p=>p.name+' '+p.score)].join(' · ');
  if (phase === PHASE.LAVA) return [round,...players.map(p=>p.name+' '+p.score+'/36')].join(' · ');
  if (phase === PHASE.ICE) return [round,...players.map(p=>p.name+' '+p.score)].join(' · ');
  if (phase === PHASE.PIXEL) return [round,...players.map(p=>p.name+' '+p.score+'/3')].join(' · ');
  if (phase === PHASE.COINS || phase === PHASE.RUSH || phase === PHASE.BLASTER || phase === PHASE.TOWER || phase === PHASE.RUN) {
    return [`${round} · ${time_left}s`, ...players.map(p => `${p.name} ${p.score}`)].join(' · ');
  }
  if (phase === PHASE.VOTING) return wording(`${round} · ${vote_left}s left to vote`, `${round} · Głosowanie ${vote_left} s`);
  if (phase === PHASE.PONG && pong.sides?.length) {
    const lives = pong.sides.map(s => match.standings.find(p => p.id === s.id).name + ' ♥' + s.lives);
    return [round, ...lives].join(' · ');
  }
  if (phase === PHASE.PONG) return wording(`${round} · Blue ${pong.s0} – ${pong.s1} Red`, `${round} · Niebiescy ${pong.s0} – ${pong.s1} Czerwoni`);
  if (phase === PHASE.RACE) return players.slice().sort((a,b)=>race.cars[a.id].rank-race.cars[b.id].rank)
    .map(p=>'P'+race.cars[p.id].rank+' '+p.name+' '+race.cars[p.id].lap+'/3').join(' · ');
  if (phase === PHASE.SUMO) return [round,...players.map(p => p.name+' ♥ '+sumo.fighters[p.id].lives)].join(' · ');
  if (phase === PHASE.FLOOR) {
    const remaining = players.filter(p => floor.alive & (1 << p.id)).length;
    return wording(`${round} · ${remaining} still on the floor`, `${round} · Na planszy ${remaining}`);
  }
  if (phase === PHASE.PAUSED) return wording(`${round} · ${match.wait_left}s to reconnect`, `${round} · Powrót w ciągu ${match.wait_left} s`);
  if (phase === PHASE.BOMB) {
    const holder = players.find(p => p.id === bomb.holder);
    if (holder) return wording(`${round} · Bomb with ${holder.name}`, `${round} · Bomba u gracza ${holder.name}`);
  }
  return round;
}

function drawSpectatorArena(canvas, state) {
  const ctx = arenaBackground(canvas, '#0e193a');
  const floor = state.floor;
  if (state.phase === PHASE.PONG) {
    const {bx, by, py0, py1} = state.pong;
    if (state.pong.sides?.length) {
      for (const s of state.pong.sides) {
        const color = COLOR_CSS[state.match.standings.find(p => p.id === s.id).color];
        ctx.save();
        ctx.strokeStyle = s.lives ? color : '#79809f';
        ctx.lineWidth = s.lives ? 3 : 16;
        ctx.beginPath();
        ctx.moveTo(s.x,s.y);
        ctx.lineTo(s.ex,s.ey);
        ctx.stroke();
        if (s.lives) {
          ctx.translate(s.px,s.py);
          ctx.rotate(Math.atan2(s.ey-s.y,s.ex-s.x));
          ctx.fillStyle = color;
          ctx.fillRect(-54,-6,108,12);
        }
        ctx.restore();
      }
      arenaDot(ctx, bx, by, 10, '#fff6df');
      return;
    }
    ctx.fillStyle = COLOR_CSS.blue;
    ctx.fillRect(14, py0 - 44, 14, 88);
    ctx.fillStyle = COLOR_CSS.red;
    ctx.fillRect(772, py1 - 44, 14, 88);
    arenaDot(ctx, bx, by, 10, '#fff6df');
    return;
  }
  if (state.phase === PHASE.CROWN) {
    for (const x of [245,555]) for (const y of [175,425]) arenaDot(ctx,x,y,42,'#695498');
    for (const x of [77,723]) arenaDot(ctx,x,300,34,'#bd63ff');
    for (const y of [90,510]) arenaDot(ctx,400,y,33,'#38eccf');
    const king = state.players.find(p=>p.id===state.crown.owner);
    arenaDot(ctx,king?.x??400,king?.y??300,king?32:17,'#ffd353');
  }
  if (state.phase === PHASE.ALIEN) {
    ctx.fillStyle='#387c41';
    ctx.fillRect(0,0,800,600);
    for(const a of state.alien.animals) if(!a.wait)
      arenaDot(ctx,a.x,a.y,10+3*a.kind,['#fff','#c8bcac','#212844','#ffc63b'][a.kind]);
    for(const p of state.players){
      const s=state.alien.craft[p.id];
      ctx.strokeStyle=COLOR_CSS[p.color];
      ctx.beginPath();
      ctx.arc(p.x,p.y,s.beam?62:35,0,Math.PI*2);
      ctx.stroke();
    }
  }
  if (state.phase === PHASE.RESCUE) {
    const {pads,target,winner,ships}=state.rescue;
    const owner=state.players.find(p=>p.id===winner);
    pads.forEach((h,k)=>{
      ctx.fillStyle='#622674';
      ctx.fillRect(16+k*112,515-h,96,h);
      ctx.fillStyle=k===target?(owner?COLOR_CSS[owner.color]:'#fff'):'#d955ab';
      ctx.fillRect(16+k*112,515-h,96,12);
    });
    for(const p of state.players){
      const s=ships[p.id];
      ctx.save();
      ctx.translate(p.x,515-p.y);
      ctx.fillStyle='white';
      ctx.fillRect(-30,-35,s.hold,4);
      ctx.rotate(s.tilt);
      ctx.fillStyle=COLOR_CSS[p.color];
      ctx.beginPath();
      ctx.moveTo(0,-25);
      ctx.lineTo(-17,24);
      ctx.lineTo(17,24);
      ctx.fill();
      ctx.restore();
    }
    return;
  }
  if (state.phase === PHASE.SHOP) {
    const colors=['#51eeff','#ffb833','#78ff84','#ff75db'];
    for(const p of state.players) {
      const b=state.shop.buyers[p.id], x=b.corner%2?715:85, y=b.corner>=2?520:80;
      arenaDot(ctx,x,y,60,COLOR_CSS[p.color]);
      arenaDot(ctx,x,y,35,colors[b.order]);
      if(b.carry>=0) arenaDot(ctx,p.x+29,p.y-25,13,colors[b.carry]);
    }
    state.shop.stock.forEach((v,k)=>arenaDot(ctx,235+110*(k%4),150+100*Math.floor(k/4),36,colors[v]??'#222449'));
  }
  if (state.phase === PHASE.ROCKET) {
    const {floor,gaps,pilots}=state.rocket, base=530+floor;
    ctx.fillStyle='#ff4466';
    ctx.fillRect(0,530,800,4);
    gaps.forEach((x,k)=>{
      for(const side of [-1,1]) for(let j=0;j<4;j++) arenaDot(ctx,j<2?x+side*(106+j*52):400+side*(400-(j-2)*44),base-200*(k+1),38,'#776399');
    });
    ctx.fillStyle='#56ffbd';
    ctx.fillRect(333,base-3010,134,10);
    for(const p of state.players) if(!pilots[p.id].dead) arenaDot(ctx,p.x,base-p.y,14,COLOR_CSS[p.color]);
    return;
  }
  if (state.phase === PHASE.STACK) {
    state.players.forEach((p,i)=>{
      const s=state.stack[p.id], x=400+200*(i-(state.players.length-1)/2);
      s.rows.forEach(([a,b,w,d],k)=>{
        ctx.fillStyle=COLOR_CSS[p.color];
        ctx.fillRect(x+(a+b)*.55-(w+d)*.28,490-25*k,(w+d)*.56,22);
      });
      if (!s.cool) {
        const [a,b,w,d]=s.rows.at(-1);
        ctx.fillStyle='#fff4bc';
        ctx.fillRect(x+(a+b+s.offset)*.55-(w+d)*.28,470-25*s.rows.length,(w+d)*.56,22);
      }
    });
    return;
  }
  if (state.phase === PHASE.LAVA) {
    const {height,ledges,climbers} = state.lava;
    state.players.forEach((p,i)=>{
      const s=climbers[p.id], left=400+(i-state.players.length/2)*200;
      ledges.forEach((x,k)=>{
        ctx.fillStyle=k && k%4===0 ? (k%8?'#58ff99':'#39adff') : '#827699';
        ctx.fillRect(left+x*200/240-40,420-(k*80-s.h)*.9,80,10);
      });
      ctx.fillStyle='#ff4520';
      ctx.fillRect(left,Math.min(560,420-(height-s.h)*.9),198,600);
      if (!s.dead) arenaDot(ctx,left+s.x*200/240,408,12,COLOR_CSS[p.color]);
    });
    return;
  }
  if (state.phase === PHASE.ICE) {
    const {zones,skaters,mode}=state.ice;
    ctx.textAlign='center';
    ctx.font='bold 24px sans-serif';
    for (const [x,y,value] of zones) {
      // Clip the rink to the half-plane nearer this seed than each other seed.
      let poly=[[0,0],[800,0],[800,600],[0,600]];
      for (const [u,v] of zones) {
        const side=([a,b])=>(2*a-x-u)*(u-x)+(2*b-y-v)*(v-y);
        const next=[];
        poly.forEach((p,i)=>{
          const q=poly[(i+1)%poly.length], a=side(p), b=side(q);
          if(a<=0) next.push(p);
          if((a<=0)!==(b<=0)) next.push(p.map((c,j)=>c+(q[j]-c)*a/(a-b)));
        });
        poly=next;
      }
      ctx.fillStyle='hsl(213 77% '+(82-4*value)+'%)';
      ctx.beginPath();
      for (const p of poly) ctx.lineTo(...p);
      ctx.closePath();
      ctx.fill();
      ctx.strokeStyle='#fff';
      ctx.stroke();
      ctx.fillStyle='#102040';
      ctx.fillText(value,x,y);
    }
    if (!mode) for (const p of state.players) {
      const s=skaters[p.id];
      ctx.strokeStyle=COLOR_CSS[p.color];
      ctx.lineWidth=8;
      ctx.beginPath();
      ctx.moveTo(p.x,p.y);
      ctx.lineTo(p.x+s.dx*(40+s.power),p.y+s.dy*(40+s.power));
      ctx.stroke();
    }
  }
  if (state.phase === PHASE.PIXEL) {
    ctx.textAlign='center';
    ctx.font='bold 21px sans-serif';
    state.players.forEach((p,i)=>{
      const x=400+196*(i-(state.players.length-1)/2);
      const a=state.pixel[p.id], color=COLOR_CSS[p.color];
      ctx.fillStyle=color;
      ctx.fillText(p.name,x,539,178);
      for (let j=0;j<3;j++) arenaDot(ctx,x+(j-1)*25,245,8,j<a.stage?color:'#354576');
      for (const [mask,y,size] of [[a.target,73,28],[a.board,290,36]]) {
        for (let k=0;k<25;k++) {
          const left=x+(k%5-2.5)*size, top=y+Math.floor(k/5)*size;
          ctx.fillStyle=mask&(1<<k)?color:'#243154';
          ctx.fillRect(left,top,size-2,size-2);
          if (y===290 && k===a.cursor) {
            ctx.lineWidth=4;
            ctx.strokeStyle='#fff';
            ctx.strokeRect(left,top,size-2,size-2);
          }
        }
      }
    });
    return;
  }
  if (state.phase === PHASE.RUN) {
    const t=state.run.ticks;
    for (let row=0;row<3;row++) {
      const y=110+190*row, sign=row===1?-1:1;
      ctx.fillStyle='#344c86';
      ctx.fillRect(15,y-77,770,154);
      if (row<2) ctx.fillRect(350+320*sign,y+77,100,36);
      arenaDot(ctx,400-200*sign,y+52*Math.sin(t*.058+2*row),22,'#ff3257');
      ctx.fillStyle='#a4ff33';
      ctx.fillRect(380-98*sign,y-38*sign-20,40,40);
      arenaDot(ctx,400,y,72,'#152643');
      ctx.fillStyle='#ff3257';
      ctx.fillRect(395+192*sign,y-70,10,140);
      ctx.save();
      ctx.translate(400,y);
      ctx.rotate(-t*.044-row);
      ctx.fillRect(-70,-6,140,12);
      ctx.restore();
    }
    ctx.fillStyle='#ffcb27';
    ctx.fillRect(716,420,8,140);
  }
  if (state.phase === PHASE.TOWER) {
    for (const p of state.players) {
      const b=state.tower.builders[p.id];
      arenaDot(ctx,b.x,b.y,65,COLOR_CSS[p.color]);
      arenaDot(ctx,b.x,b.y,56,'#24365b');
    }
    for (const k of state.tower.bricks) {
      if (!k.kind) continue;
      ctx.fillStyle=['','#ff5376','#49afff','#30e5b3','#ae71ff','#ffd132'][k.kind];
      ctx.fillRect(k.x-18,k.y-12,36,24);
    }
  }
  if (state.phase === PHASE.TRAILS) {
    for (const p of state.players) {
      const r=state.trails.riders[p.id];
      let x=r.sx*20+10, y=r.sy*20+10;
      ctx.strokeStyle=COLOR_CSS[p.color];
      ctx.lineWidth=7;
      ctx.beginPath();
      ctx.moveTo(x,y);
      for (const d of r.path) {
        x+=[20,0,-20,0][d]; y+=[0,20,0,-20][d];
        ctx.lineTo(x,y);
      }
      ctx.lineTo(p.x,p.y);
      ctx.stroke();
      if (r.alive) arenaDot(ctx,p.x,p.y,11,COLOR_CSS[p.color]);
    }
    return;
  }
  if (state.phase === PHASE.BLASTER) {
    for (const [x,y,r] of state.battle.cover) {
      arenaDot(ctx,x,y,r,'#ff496c');
      arenaDot(ctx,x,y,r-4,'#252845');
    }
    for (const p of state.players) {
      const g=state.battle.guns[p.id];
      if (!g.beam) continue;
      ctx.strokeStyle=COLOR_CSS[p.color];
      ctx.lineWidth=6;
      ctx.beginPath();
      ctx.moveTo(g.ray[0],g.ray[1]);
      ctx.lineTo(g.ray[2],g.ray[3]);
      ctx.stroke();
    }
  }
  if (state.phase === PHASE.RACE) {
    const points=state.race.track;
    ctx.save();
    ctx.beginPath();
    ctx.moveTo(...points[0]);
    points.forEach(([x,y],i)=>{
      const [a,b]=points[(i+points.length-1)%points.length];
      const [c,d]=points[(i+1)%points.length], [e,f]=points[(i+2)%points.length];
      ctx.bezierCurveTo(x+(c-a)/6,y+(d-b)/6,c-(e-x)/6,d-(f-y)/6,c,d);
    });
    ctx.closePath();
    for(const [w,color] of [[104,'#beff44'],[94,'#303954']]) {
      ctx.lineWidth=w; ctx.strokeStyle=color; ctx.stroke();
    }
    ctx.restore();
    for (const k of [2,8,14]) arenaDot(ctx,...points[k],15,'#9747ff');
    for (const obj of state.race.objects || [])
      arenaDot(ctx,obj.x,obj.y,obj.type===3?21:13,['','#fff2ab','#ff3557','#08091a'][obj.type]);
  }
  if (state.phase === PHASE.RUSH) {
    const {cells,pickup,kind} = state.rush;
    const colors = Object.fromEntries(state.match.standings.map(p => [p.id,COLOR_CSS[p.color]]));
    for (let k=0;k<cells.length;k++) {
      ctx.fillStyle = colors[cells[k]] ?? '#26355a';
      ctx.fillRect(k%16*50,Math.floor(k/16)*50,48,48);
    }
    if (pickup>=0) arenaDot(ctx,pickup%16*50+25,Math.floor(pickup/16)*50+25,19,kind>0?'#ffc348':'#ff54d7');
  }
  if (state.phase === PHASE.SUMO) {
    arenaDot(ctx,400,300,state.sumo.radius,'#ff9944');
    arenaDot(ctx,400,300,state.sumo.radius-6,'#252845');
  }
  if (state.phase === PHASE.COINS) drawCoins(ctx, state.coins);
  if (state.phase === PHASE.FLOOR && floor) {
    const width = canvas.width / floor.cols, height = canvas.height / floor.rows;
    for (const [i, tile] of Array.from(floor.tiles).entries()) {
      if (tile === 'x') continue;
      const x = i % floor.cols * width, y = Math.floor(i / floor.cols) * height;
      ctx.fillStyle = tile === 'w' ? '#ad5e31' : '#394d93';
      ctx.fillRect(x + 2, y + 2, width - 4, height - 4);
      if (tile === 'w') {
        ctx.strokeStyle = '#0d252b';
        ctx.lineWidth = 4;
        ctx.beginPath();
        ctx.moveTo(x + 12, y + 12);
        ctx.lineTo(x + width * .4, y + height * .53);
        ctx.lineTo(x + width * .6, y + height * .4);
        ctx.lineTo(x + width - 12, y + height - 12);
        ctx.stroke();
      }
    }
  }
  ctx.font = 'bold 26px sans-serif';
  ctx.textAlign = 'center';
  for (const player of state.players) {
    if (state.phase===PHASE.BLASTER) {
      const gun=state.battle.guns[player.id];
      if (gun.out) continue;
      if (gun.shield || gun.dodge) arenaDot(ctx,player.x,player.y,29,'#39eaff');
      ctx.fillStyle='#6affbb';
      ctx.fillRect(player.x-20,player.y+25,gun.hp*10,5);
    }
    if (state.phase === PHASE.SUMO && state.sumo.fighters[player.id].out) continue;
    if (state.phase === PHASE.FLOOR && !(floor?.alive & (1 << player.id))) continue;
    if (state.run?.runners[player.id].jump) arenaDot(ctx,player.x,player.y,29,'#fff6df');
    if (state.phase === PHASE.BOMB && player.id === state.bomb.holder) {
      arenaDot(ctx, player.x, player.y, 31, '#fff6df');
    }
    if (state.phase===PHASE.RACE && state.race.cars[player.id].shield)
      arenaDot(ctx,player.x,player.y,29,'#39eaff');
    arenaDot(ctx, player.x, player.y, 22, COLOR_CSS[player.color] ?? '#fff6df');
    if (state.tower?.builders[player.id].carry) arenaDot(ctx,player.x,player.y,10,'#fff6df');
    ctx.fillStyle = '#fff6df';
    const x = Math.max(75, Math.min(725, player.x));
    ctx.fillText(player.name, x, player.y < 60 ? player.y + 44 : player.y - 31, 150);
  }
}
