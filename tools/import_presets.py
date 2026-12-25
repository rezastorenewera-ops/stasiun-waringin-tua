"""write Godot texture import presets: colour lossless + mipmaps, normals two-channel (BC5), masks compressed"""
import glob,os
T=os.path.dirname(os.path.abspath(__file__))+'/../godot/textures/'
for f in sorted(glob.glob(T+'*.png')+glob.glob(T+'*.jpg')):
    n=os.path.basename(f); st=n.rsplit('.',1)[0]; nr=st.endswith('_nrm'); mask=st.endswith(('_rha','_orm')); mode=2 if (nr or mask) else 0
    p={'compress/mode':mode,'compress/high_quality':'false','compress/normal_map':1 if nr else 2,'compress/channel_pack':0,'mipmaps/generate':'true','mipmaps/limit':-1,'roughness/mode':1,'process/fix_alpha_border':'false','process/premult_alpha':'false','process/normal_map_invert_y':'false','process/hdr_as_srgb':'false','process/size_limit':0,'detect_3d/compress_to':0}
    if os.path.exists(f+'.import') and 'uid=' in open(f+'.import').read(): continue
    open(f+'.import','w').write(f'[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://textures/{n}"\n\n[params]\n\n'+'\n'.join(f'{k}={v}' for k,v in p.items())+'\n')
