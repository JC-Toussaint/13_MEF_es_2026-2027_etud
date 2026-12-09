% gen_MOS(nom, VG, sigma, tox, W, eps_ox, eps_si, rho_si, nx_ox, nx_si, ny)
%
% Genere un fichier .pro (meme format que electrostatique.pro) pour une
% capacite MOS 1D vue en coupe :  grille | SiO2 | Si (zone desertee)
%
%   x = 0          : grille metallique          -> Dirichlet V = VG
%   0 < x < tox    : oxyde SiO2 (region 1)       rho = 0
%   x = tox        : interface Si/SiO2 (region 4, elements lineiques)
%                    charge surfacique sigma [C/m^2]
%   tox < x < tox+W: silicium deserte (region 2) rho = rho_si [C/m^3]
%   x = tox+W      : limite de la zone desertee -> Dirichlet V = 0 (volume)
%   y = 0 et y = H : Neumann homogene (region 3) : dispositif infini en y
%
% Toutes les longueurs sont en metres, VG en volts.
% Maillage : rectangles coupes en 2 triangles (orientation directe).
% nx_ox, nx_si, ny (optionnels, defaut 10, 20, 4) : nombre d'elements dans
% l'oxyde, dans le silicium et selon y.
%
% Exemples d'utilisation
% ----------------------
%   q = 1.602176634e-19;  eps0 = 8.8541878128e-12;
%
%   % 1) Oxyde de 100 nm sans charge d'interface, Si dope 1e16 cm^-3
%   %    deserte sur 304 nm, grille a 2.12 V (seuil) :
%   gen_MOS('MOS_ex1.pro', 2.12, 0, 100e-9, 304e-9, 3.9, 11.7, -q*1e22);
%
%   % 2) Meme structure avec Nf = 1e12 cm^-2 charges positives a
%   %    l'interface (sigma = q*Nf, Nf converti en m^-2) :
%   gen_MOS('MOS_ex2.pro', 2.12, q*1e16, 100e-9, 304e-9, 3.9, 11.7, -q*1e22);
%
%   % 3) MOS moderne : oxyde de 2 nm, Si dope 1e18 cm^-3 (ZCE ~ 35 nm), VG = 1 V,
%   %    Nf = 1e10 cm^-2, maillage plus fin dans l'oxyde :
%   gen_MOS('MOS_ex3.pro', 1.0, q*1e14, 2e-9, 35e-9, 3.9, 11.7, -q*1e24, 20, 40, 4);
%
%   % 4) Cas purement dielectrique (sans charge d'espace dans le Si), pour
%   %    isoler l'effet de sigma :
%   gen_MOS('MOS_ex4.pro', 0, q*1e16, 100e-9, 300e-9, 3.9, 11.7, 0);
%
%   % Resolution avec les fonctions du projet :
%   [fem, err] = lecture_probleme('MOS_ex2.pro');
%   fem = solution(fem);
%   affichage_solution(fem);
%   profil(fem, 200, 0, 100e-9, 404e-9, 100e-9);  % de x=0 a x=tox+W, a y=100 nm (H = (tox+W)/2 = 202 nm)
%
% Voir demo_MOS.m pour le calcul des valeurs coherentes (VT, Wmax, dVT).

function gen_MOS(nom, VG, sigma, tox, W, eps_ox, eps_si, rho_si, nx_ox, nx_si, ny)

if nargin < 9
    nx_ox = 10;   % elements dans l'epaisseur d'oxyde
    nx_si = 20;   % elements dans la zone desertee
    ny    = 4;    % elements selon y (solution independante de y)
end

L = tox + W;
H = L/2;                       % hauteur arbitraire (Neumann en haut/bas)

% abscisses : maillage uniforme dans chaque couche, noeud commun en x=tox
xs = [linspace(0, tox, nx_ox+1), tox + (1:nx_si)*W/nx_si];
ys = linspace(0, H, ny+1);
nx = nx_ox + nx_si;
num = @(i,j) j*(nx+1) + i + 1; % i=0..nx, j=0..ny

NP = (nx+1)*(ny+1);
NT = 2*nx*ny;                  % triangles
NL = 2*nx + ny;                % segments : haut + bas + interface
f = fopen(nom, 'w');

fprintf(f, 'NOEUDS\n %d\n', NP);
for j = 0:ny
    for i = 0:nx
        fprintf(f, '%5d  %.6e  %.6e\n', num(i,j), xs(i+1), ys(j+1));
    end
end

fprintf(f, '\nELEMENTS_SURFACIQUES_&_LINEIQUES\n %d\n', NT+NL);
for j = 0:ny-1
    for i = 0:nx-1
        if i < nx_ox, rg = 1; else, rg = 2; end
        n1 = num(i,j); n2 = num(i+1,j); n3 = num(i+1,j+1); n4 = num(i,j+1);
        fprintf(f, ' 2 3 %d  %d %d %d\n', rg, n1, n2, n3);
        fprintf(f, ' 2 3 %d  %d %d %d\n', rg, n1, n3, n4);
    end
end
for i = 0:nx-1                 % bords bas et haut (Neumann homogene)
    fprintf(f, ' 1 2 3  %d %d\n', num(i,0),  num(i+1,0));
    fprintf(f, ' 1 2 3  %d %d\n', num(i,ny), num(i+1,ny));
end
for j = 0:ny-1                 % interface Si/SiO2 : charge sigma
    fprintf(f, ' 1 2 4  %d %d\n', num(nx_ox,j), num(nx_ox,j+1));
end

% eps_r   rho[C/m3]   Dn[C/m2]   sigma[C/m2]
fprintf(f, '\nAFFECTATION_PROPRIETES_PHYSIQUES\n 4\n');
fprintf(f, ' %g  %.6e  0  0\n', eps_ox, 0);
fprintf(f, ' %g  %.6e  0  0\n', eps_si, rho_si);
fprintf(f, ' 0  0  0  0\n');
fprintf(f, ' 0  0  0  %.6e\n', sigma);

fprintf(f, '\nCONDITIONS_AUX_LIMITES\n %d\n', 2*(ny+1));
for j = 0:ny
    fprintf(f, ' %d  %.6f\n', num(0,j),  VG);   % grille
    fprintf(f, ' %d  %.6f\n', num(nx,j), 0.0);  % substrat
end
fclose(f);
