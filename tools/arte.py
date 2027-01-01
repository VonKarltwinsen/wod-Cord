"""Regenera TODOS los dibujos del juego: python3 tools/arte.py"""
import os,arte_casillas,arte_objetos,arte_mobiliario,arte_personajes,arte_ciudad,fuente
d=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','art'); os.makedirs(d+'/fuentes',exist_ok=True)
for m in(arte_casillas,arte_objetos,arte_personajes,arte_ciudad): m.genera(d)
fuente.main(d+'/fuentes'); print('Dibujos regenerados')
