%% BOLUM 16 - Operasyonel yeterlilik ve guvenilirlik
clear; clc; close all;
H=4800; R=100;
% Bolum 15 - Teknik Ozellikler Dahil, rota bazli TA-02 kapasitesi
Q=[29217;36385.96;10190.86;27297.64;10190.86;23108.50;15706.42;17164.58;4107.98;7811.70;7575.76;7500];
K=[384;3072;2400;384;576;144;144;144;144;576;200;200];
N=ceil(Q./K); assert(sum(N)==694);
O=[1;1;1;2;2;3;3;4;4;5;6;7]; D=[2;3;5;3;5;4;6;3;6;6;7;8];
xy=[.9 1.3;4.25 1.75;2.5 1.785714;7 1;5 3.5;7 2.5;6.833333 3.833333;7.1 5.6]*sqrt(10);
dist=sqrt((xy(:,1)-xy(:,1)').^2+(xy(:,2)-xy(:,2)').^2);
d=dist(sub2ind(size(dist),O,D));
s=1.5+d/(2500/60)+d/(3500/60); W=sum(N.*s);
Girdi=table(compose("R%02d",(1:12)'),Q,K,N,d,s,N.*s,'VariableNames',{'Rota','AdetHafta','AdetSefer','SeferHafta','Mesafe_m','Sefer_dk','IsYuku_dk'});
fprintf('Haftalik sefer: %d | Is yuku: %.2f dk | Efektif doluluk: %.2f %% | Maliyet: %.2f TL\n',sum(N),W,100*W/(H*.9),61+4*W); disp(Girdi);
% Ariza parametreleri senaryo kabuludur; takvimde calismaya hazir sure.
MTBF=2160; MTTR=240; rng(42,'twister');
root=fullfile(getenv('USERPROFILE'),'Desktop'); if ~isfolder(root), root=pwd; end
folder=fullfile(root,'BOLUM16'); if ~isfolder(folder), mkdir(folder); end
% Her tekrar icin ortak talep ve ariza takvimleri. 4 talep bicimi.
A=cell(R,4); J=A; F=cell(R,2);
for r=1:R
 for b=1:2
  % Takvim bazli ariza: beklemede de ariza olabilir. Ilk durum durağan.
  t=0; z=zeros(0,2); down=rand<MTTR/(MTBF+MTTR);
  if down, e=-MTTR*log(max(rand,realmin)); z=[0 e]; t=e; end
  while t<H
   t=t-MTBF*log(max(rand,realmin)); e=t-MTTR*log(max(rand,realmin));
   if t<H, z=[z;t e]; end; t=e;
  end
  F{r,b}=z;
 end
 for mode=1:4
  t=[]; j=[];
  for k=1:12
   switch mode
    case 1, a=((0:N(k)-1)'+rand)*H/N(k);
    case 2
     a=[]; tt=0; while true, tt=tt-log(max(rand,realmin))*H/N(k); if tt>=H, break; end; a=[a;tt]; end
    case 3 % Ayni haftalik adet, vardiya basindaki ilk 120 dk icinde
     a=sort(randi(10,N(k),1)*480-480+120*rand(N(k),1));
    case 4 % Ayni haftalik adet, 30 ortak sevk penceresinde eszamanli
     a=160*randi([0 29],N(k),1);
   end
   t=[t;a]; j=[j;repmat(k,numel(a),1)];
  end
  % Eszamanli talepler icin rastgele fakat ortak bag bozma sirasi
  [~,ix]=sortrows([t rand(size(t))],[1 2]); A{r,mode}=t(ix); J{r,mode}=j(ix);
 end
end
% Referans: Bolum 15 sureleri, katsayi ile kullanilabilirlik.
V=zeros(R,16); for r=1:R, V(r,:)=run(A{r,2},J{r,2},H,1,0,{},O,D,dist,s); end
ref=summaryrow(V,0,2,1);
M=[];
for mode=1:4
 for config=1:3
  V=zeros(R,16);
  for r=1:R, V(r,:)=run(A{r,mode},J{r,mode},H,config,1,F(r,:),O,D,dist,s); end
  M=[M;summaryrow(V,config,mode,1)];
 end
end
names={'Senaryo','TalepTipi','TalepCarpani','Gelen','Tamamlanan','Kalan','OrtBekleme_dk','P95Bekleme_dk','MaksBekleme_dk','Termin5_pct','Termin10_pct','Termin15_pct','OrtKuyruk','BosMesafe_m','Kesinti_dk','YedekIs_dk','Maliyet_TL','NominalDoluluk_pct','EfektifDoluluk_pct','BeklemeGAAlt','BeklemeGAUst'};
T=array2table(M,'VariableNames',names); B=array2table(ref,'VariableNames',names); disp(B); disp(T);
% Onceki dinamik analiz: ayni deterministik kapasite kurali, referans sureler.
p=(0:10:2000)'; y=ceil(W*(1+p/100)/(H*.9*.9)); U=100*W*(1+p/100)./(H*.9*y);
G=table(p,y,U,'VariableNames',{'TalepArtisi_pct','Arac','TeorikDoluluk_pct'});
file=fullfile(folder,'Bolum16_Guncel_Sonuclar.xlsx'); if isfile(file), delete(file); end
writetable(Girdi,file,'Sheet','Rota Girdileri'); writetable(B,file,'Sheet','Referans'); writetable(T,file,'Sheet','12 Senaryo'); writetable(G,file,'Sheet','Kapasite Esikleri');
figure('Color','w'); tiledlayout(2,2); nexttile; bar(reshape(T.OrtBekleme_dk,3,4)'); ylabel('dk'); title('Ortalama bekleme'); legend('S1','S2','S3'); nexttile; bar(reshape(T.Termin5_pct,3,4)'); ylabel('%'); title('5 dk teslim'); nexttile; bar(reshape(T.Maliyet_TL,3,4)'); ylabel('TL'); title('Haftalik maliyet'); nexttile; bar(reshape(T.Kesinti_dk,3,4)'); ylabel('dk'); title('Tum kaynaklar arizali'); exportgraphics(gcf,fullfile(folder,'Operasyonel_Senaryolar_Guncel.png'),'Resolution',300);
figure('Color','w'); tiledlayout(2,1); nexttile; plot(p,U); yline(90); ylabel('%'); nexttile; stairs(p,y); xlabel('Talep artisi (%)'); ylabel('Arac'); exportgraphics(gcf,fullfile(folder,'Kapasite_Esikleri_Guncel.png'),'Resolution',300);
figure('Color','w'); bar(reshape(T.EfektifDoluluk_pct,3,4)'); ylabel('%'); xlabel('Talep tipi'); title('Kurulu arac basina efektif doluluk'); legend('S1','S2','S3'); exportgraphics(gcf,fullfile(folder,'Kapasite_Kullanimi_Guncel.png'),'Resolution',300);
fprintf('Kayit: %s\n',folder);
function row=summaryrow(V,c,m,f)
 a=mean(V,1); ci=1.9842*std(V(:,4))/sqrt(size(V,1));
 row=[c m f a(1:5) max(V(:,6)) a(7:16) max(0,a(4)-ci) a(4)+ci];
end
function v=run(t,j,H,c,explicit,F,O,D,dist,s)
 n=numel(t); y=1+(c==2); free=zeros(y,1); loc=ones(y,1); w=zeros(n,1); finish=w; q=0; empty=0; work=0; spare=0;
 if explicit
  if c==1, cal={F{1}}; elseif c==2, cal=F; else, cal={intersectIntervals(F{1},F{2})}; end
 else, cal={zeros(0,2)}; end
 for i=1:n
  k=j(i); best=inf; b=1; st=0; dur=0; em=0;
  for z=1:y
   if explicit, e=dist(loc(z),O(k)); h=1.5+dist(O(k),D(k))/(2500/60)+e/(3500/60); else, e=0; h=s(k)/.9; end
   start=advance(max(t(i),free(z)),cal{z}); fin=consume(start,h,cal{z});
   if fin<best, best=fin; b=z; st=start; dur=h; em=e; end
  end
  w(i)=st-t(i); finish(i)=best; free(b)=best; loc(b)=D(k); q=q+max(0,min(H,st)-t(i)); empty=empty+em*(st<H);
  if explicit, work=work+max(0,min(H,best)-st-overlap(cal{b},st,min(H,best))); else, work=work+.9*max(0,min(H,best)-st); end
  if explicit && c==3, spare=spare+max(0,overlap(F{1},st,min(H,best))-overlap(cal{1},st,min(H,best))); end
 end
 sys=finish-t; sorted=sort(w); p95=0; if n>0, p95=sorted(ceil(.95*n)); end
 if explicit, cut=overlap(cal{1},0,H); if c==2, cut=overlap(intersectIntervals(F{1},F{2}),0,H); end; else, cut=0; end
 done=sum(finish<=H); cost=61*(1+(c>1))+4*work;
 % Kurulu arac basina ortalama doluluk; yedek de kurulu kapasiteye dahildir.
 installed=1+(c>1); nominal=100*work/(H*installed);
 if explicit, available=H-overlap(F{1},0,H); if installed==2, available=available+H-overlap(F{2},0,H); end; else, available=.9*H; end
 effective=100*work/max(available,eps);
 v=[n done n-done mean([w;zeros(n==0,1)]) p95 max([0;w]) 100*sum(sys<=5)/max(n,1) 100*sum(sys<=10)/max(n,1) 100*sum(sys<=15)/max(n,1) q/H empty cut spare cost nominal effective];

end
function t=advance(t,F)
 for k=1:size(F,1), if t>=F(k,1)&&t<F(k,2), t=F(k,2); end; end
end
function e=consume(t,h,F)
 e=t+h; for k=1:size(F,1), if F(k,2)<=t, continue; end; if F(k,1)>=e, break; end; e=e+F(k,2)-max(t,F(k,1)); end
end
function v=overlap(F,a,b)
 if b<=a, v=0; else, v=sum(max(0,min(b,F(:,2))-max(a,F(:,1)))); end
end
function Z=intersectIntervals(A,B)
 Z=zeros(0,2); for i=1:size(A,1), for j=1:size(B,1), a=max(A(i,1),B(j,1)); b=min(A(i,2),B(j,2)); if b>a, Z=[Z;a b]; end; end; end
end
