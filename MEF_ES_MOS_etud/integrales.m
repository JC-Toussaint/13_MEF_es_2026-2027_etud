% [AE,BE]= integrales(fem, ne) 
% Calcul des matrices elementaires AE et BE
% Entree/
% structure fem et le numero ne de l'element triangulaire a traiter
% Sortie/
% matrices elementaires AE et BE

function [AE,BE]= integrales(fem, ne)  
% fem.elt(ne) : element en cours de traitement
% recuperer les poids et abscisses en fonction du type d elements
% polynomes de Lagrange associes a ses noeuds ainsi que leurs
% gradients

% traitement de l'element e=fem.elt(ne)
e=fem.elt(ne);
NBN=e.NBN;

AE=zeros(NBN,NBN);
BE=zeros(NBN);

% permittivité du vide
eps0=1/(36*pi*1e9);

switch (e.TYP)
       case 1 % cas lineique
                % chargement des polynomes de Lagrange pour segment a 2 noeuds 
                [gauss]=polynomes_S2(fem, ne);
                nrg=e.NRG; %numero de region de l'element
                Dn=fem.equ.Dn(nrg);
                sigma =fem.equ.sigma (nrg);
                
                NPI=gauss.NPI;
                pds=gauss.pds;
                detJ=gauss.detJ;

% A COMPLETER %
                    
       case 2 % cas surfacique
                % chargement des polynomes de Lagrange pour triangle a 3 noeuds
                [gauss]=polynomes_T3(fem, ne);

                nrg=e.NRG; %numero de region de l'element
                eps=eps0*fem.equ.eps(nrg);
                rho=fem.equ.rho(nrg);  

                NPI=gauss.NPI;
                pds=gauss.pds;
                detJ=gauss.detJ;

% A COMPLETER %
      end;


