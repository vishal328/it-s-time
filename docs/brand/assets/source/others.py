import os,json
import avatar as A
O='/mnt/project-files/assets/'
P='#895CF6';K='#F472B6';INK='#2B2540'
# ---------- props for empty states (64x64, same flat style as gifts)
PROPS={
'bubble':f'<path d="M10 14 C10 9 14 6 19 6 H45 C50 6 54 9 54 14 V34 C54 39 50 42 45 42 H26 L15 52 V42 H19 C14 42 10 39 10 34Z" fill="{P}"/><circle cx="23" cy="24" r="3.4" fill="#fff"/><circle cx="32" cy="24" r="3.4" fill="#fff"/><circle cx="41" cy="24" r="3.4" fill="#fff"/>',
'search':f'<circle cx="27" cy="27" r="16" fill="#EDE7FF" stroke="{P}" stroke-width="6"/><path d="M39 39 L53 53" stroke="{P}" stroke-width="8" stroke-linecap="round"/><path d="M19 22 C21 18 25 16 29 17" stroke="#fff" stroke-width="3" fill="none" stroke-linecap="round"/>',
'pencil':f'<path d="M14 50 L18 36 L44 10 L54 20 L28 46Z" fill="{P}"/><path d="M44 10 L54 20 L58 16 C60 14 60 11 58 9 L55 6 C53 4 50 4 48 6Z" fill="{K}"/><path d="M14 50 L18 36 L28 46Z" fill="#FDE68A"/><path d="M14 50 L16 43 L21 48Z" fill="{INK}"/>',
'mail':f'<rect x="8" y="16" width="48" height="34" rx="6" fill="{P}"/><path d="M10 19 L32 36 L54 19" stroke="#fff" stroke-width="4" fill="none" stroke-linejoin="round"/><circle cx="52" cy="16" r="7" fill="{K}"/>',
'bell':f'<path d="M32 8 C22 8 16 16 16 26 V36 L10 44 H54 L48 36 V26 C48 16 42 8 32 8Z" fill="#FCD34D"/><path d="M26 48 C26 52 29 55 32 55 C35 55 38 52 38 48Z" fill="#F59E0B"/><path d="M22 24 C23 19 26 16 30 15" stroke="#fff" stroke-width="3" fill="none" stroke-linecap="round" opacity=".7"/>',
'gift':f'<rect x="10" y="24" width="44" height="12" rx="3" fill="{K}"/><rect x="13" y="36" width="38" height="20" rx="3" fill="{P}"/><rect x="29" y="24" width="6" height="32" fill="#FCD34D"/><path d="M32 24 C26 14 16 14 18 20 C19 24 26 24 32 24 C38 24 45 24 46 20 C48 14 38 14 32 24Z" fill="#FCD34D"/>',
'shield':f'<path d="M32 6 L54 14 V30 C54 44 44 54 32 58 C20 54 10 44 10 30 V14Z" fill="{P}"/><path d="M32 6 L54 14 V30 C54 44 44 54 32 58Z" fill="#6D3FE0"/><path d="M22 32 L29 39 L43 24" stroke="#fff" stroke-width="5" fill="none" stroke-linecap="round" stroke-linejoin="round"/>',
'moon':'<path d="M40 8 C28 10 20 20 20 32 C20 45 30 55 43 55 C48 55 52 54 56 51 C42 50 33 40 33 27 C33 19 36 12 40 8Z" fill="#FCD34D"/><circle cx="50" cy="14" r="2.4" fill="#fff"/><circle cx="14" cy="22" r="1.8" fill="#fff"/><circle cx="56" cy="32" r="1.6" fill="#fff"/>',
'friends':f'<circle cx="22" cy="22" r="9" fill="{P}"/><path d="M8 50 C8 38 14 33 22 33 C30 33 36 38 36 50Z" fill="{P}"/><circle cx="43" cy="24" r="8" fill="{K}"/><path d="M30 52 C30 41 36 36 43 36 C50 36 56 41 56 52Z" fill="{K}"/>',
'seedling':'<path d="M32 58 V30" stroke="#16A34A" stroke-width="4" stroke-linecap="round"/><path d="M32 34 C20 34 12 26 12 14 C24 14 32 22 32 34Z" fill="#4ADE80"/><path d="M32 30 C32 19 39 12 52 12 C52 24 44 30 32 30Z" fill="#22C55E"/><ellipse cx="32" cy="58" rx="14" ry="3" fill="#E9E1FF"/>'}
EMPTY=[ # key, title, line, avatar, prop, dark
('discover-none','No one found','Try changing your filter.',dict(body='round',color='#93C5FD',eyes='big',mouth='o',top='antenna',extra='none',bg='#DBEAFE'),'search',False),
('match-none','No one available right now','Try changing your filters or come back later.',dict(body='blob',color='#C4B5FD',eyes='sleepy',mouth='smile',top='none',extra='blush',bg='#2B2540'),'moon',True),
('feed-none','No posts yet','Follow people to see their posts here.',dict(body='tall',color='#86EFAC',eyes='happy',mouth='smile',top='sprout',extra='none',bg='#DCFCE7'),'seedling',False),
('myposts-none','Share your first post','Your posts will show up here.',dict(body='wide',color='#FDBA74',eyes='wink',mouth='tongue',top='ears',extra='freckles',bg='#FFEBD6'),'pencil',False),
('chats-none','No chats here','Find someone on Discover and say hi.',dict(body='blob',color='#B9A3F5',eyes='dots',mouth='open',top='horns',extra='none',bg='#EDE7FF'),'bubble',False),
('requests-none','No requests','New message requests will land here.',dict(body='round',color='#F9A8D4',eyes='happy',mouth='smile',top='none',extra='bow',bg='#FFE4F1'),'mail',False),
('followers-none','Nobody here yet','When people follow you, they show up here.',dict(body='wide',color='#5EEAD4',eyes='three',mouth='smile',top='none',extra='none',bg='#CCFBF1'),'friends',False),
('notifications-none','Nothing here yet','Likes, follows and requests will show up here.',dict(body='tall',color='#FDE68A',eyes='sleepy',mouth='flat',top='halo',extra='none',bg='#FEF9C3'),'bell',False),
('gifts-none','No gifts yet','Gifts you send and receive will show up here.',dict(body='blob',color='#E879F9',eyes='big',mouth='open',top='ears',extra='blush',bg='#FBCFE8'),'gift',False),
('blocked-none','No blocked users','People you block will be listed here.',dict(body='round',color='#9CA3AF',eyes='happy',mouth='smile',top='halo',extra='glasses',bg='#F3F4F6'),'shield',False)]
def empty_svg(av,prop,dark,i):
    halo='#2E2850' if dark else '#F1EBFF'
    a=A.compose(av,None,f'e{i}').replace('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">','<svg x="30" y="20" width="100" height="100" viewBox="0 0 100 100">')
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 160 140" width="160" height="140">'
            f'<ellipse cx="80" cy="74" rx="72" ry="62" fill="{halo}"/><ellipse cx="80" cy="128" rx="34" ry="5" fill="{INK}" opacity=".08"/>{a}'
            f'<circle cx="122" cy="34" r="25" fill="{"#1C1833" if dark else "#fff"}"/><svg x="104" y="16" width="36" height="36" viewBox="0 0 64 64">{PROPS[prop]}</svg></svg>')
# ---------- achievements (24px stroke glyphs inside a medallion)
GLY={
'first-hello':'<path d="M4 6 C4 4.9 4.9 4 6 4 H18 C19.1 4 20 4.9 20 6 V14 C20 15.1 19.1 16 18 16 H10 L6 20 V16 H6 C4.9 16 4 15.1 4 14Z"/><path d="M9 8 V12 M9 10 H12 M12 8 V12 M15 8 V12"/>',
'first-post':'<path d="M4 20 L5 15 L15 5 L19 9 L9 19Z"/><path d="M13 7 L17 11"/>',
'explorer':'<circle cx="12" cy="12" r="9"/><path d="M15.5 8.5 L13.5 13.5 L8.5 15.5 L10.5 10.5Z"/>',
'social-butterfly':'<path d="M12 7 V19"/><path d="M12 10 C9 4 3 4 3 8 C3 12 8 13 12 12 C16 13 21 12 21 8 C21 4 15 4 12 10Z"/><path d="M12 13 C9 13 6 15 7 18 C8 20 11 18 12 15 C13 18 16 20 17 18 C18 15 15 13 12 13Z"/>',
'first-connection':'<circle cx="9" cy="12" r="5"/><circle cx="15" cy="12" r="5"/>',
'vibra-creator':'<path d="M12 3 L14.3 9 L20.5 9.3 L15.7 13.3 L17.3 19.5 L12 16 L6.7 19.5 L8.3 13.3 L3.5 9.3 L9.7 9Z"/>',
'gift-giver':'<rect x="4" y="9" width="16" height="4" rx="1"/><path d="M6 13 V20 H18 V13 M12 9 V20"/><path d="M12 9 C10 5 7 5 7.5 7.5 C8 9 12 9 12 9 C12 9 16 9 16.5 7.5 C17 5 14 5 12 9Z"/>',
'soulmate':'<path d="M9 18 C4 14.5 3 12 3 10 C3 8 4.5 6.5 6.5 6.5 C7.8 6.5 8.6 7.2 9 8 C9.4 7.2 10.2 6.5 11.5 6.5 C13.5 6.5 15 8 15 10 C15 12 14 14.5 9 18Z"/><path d="M15 15.5 C18.5 13 21 11 21 9 C21 7.5 20 6.5 18.5 6.5 C17.5 6.5 16.8 7 16.5 7.6"/>'}
ACH=[('first-hello','First Hello'),('first-post','First Post'),('explorer','Explorer'),('social-butterfly','Social Butterfly'),('first-connection','First Connection'),('vibra-creator','Vibra Creator'),('gift-giver','Gift Giver'),('soulmate','SOULMATE')]
def badge(k,earned):
    bg='url(#bg)' if earned else '#EEEBF6'; fg='#fff' if earned else '#B8B3CC'
    d=('<defs><linearGradient id="bg" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#895CF6"/><stop offset=".55" stop-color="#B57BF7"/><stop offset="1" stop-color="#F472B6"/></linearGradient></defs>' if earned else '')
    ring='<circle cx="32" cy="32" r="25" fill="none" stroke="#fff" stroke-opacity=".35" stroke-width="2"/>' if earned else ''
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" width="64" height="64">{d}<circle cx="32" cy="32" r="30" fill="{bg}"/>{ring}'
            f'<g transform="translate(16 16) scale(1.333)" fill="none" stroke="{fg}" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round">{GLY[k]}</g></svg>')
if __name__=='__main__':
    import gifts as Gf
    os.makedirs(O+'gifts',exist_ok=True)
    for k,nm,pr in Gf.GIFTS: open(O+f'gifts/gift-{k}.svg','w').write(Gf.svg(k))
    open(O+'gifts/currency-diamond.svg','w').write(Gf.svg('diamond'))
    json.dump([{'id':k,'name':nm,'diamonds':pr,'asset':f'gift-{k}.svg'} for k,nm,pr in Gf.GIFTS],open(O+'gifts/gifts.json','w'),indent=1)
    os.makedirs(O+'empty-states',exist_ok=True)
    for i,(k,t,l,av,pr,dk) in enumerate(EMPTY): open(O+f'empty-states/empty-{k}.svg','w').write(empty_svg(av,pr,dk,i))
    json.dump([{'id':k,'title':t,'body':l,'asset':f'empty-{k}.svg','darkBackground':dk} for k,t,l,av,pr,dk in EMPTY],open(O+'empty-states/empty-states.json','w'),indent=1)
    os.makedirs(O+'achievements',exist_ok=True)
    for k,nm in ACH:
        open(O+f'achievements/ach-{k}.svg','w').write(badge(k,True))
        open(O+f'achievements/ach-{k}-locked.svg','w').write(badge(k,False))
    print('ok')
