// Сумісність: якщо браузер узяв зі свого кешу стару сторінку демо, тихо перезавантажуємо на нову версію.
(function(){try{var k='stratehiya-reload';if(sessionStorage.getItem(k))return;sessionStorage.setItem(k,'1');
var u=location.pathname.replace(/[^\/]*$/,'')+'?v='+Date.now();location.replace(u);}catch(e){location.reload();}})();
