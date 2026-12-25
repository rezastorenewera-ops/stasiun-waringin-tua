"""import settings of the light picture's textures: BC7 with mipmaps for scans, lossless for data that must stay exact"""
import glob,os
D=os.path.dirname(os.path.abspath(__file__))+'/../game/lite/textures/'
for f in sorted(glob.glob(D+'*.png')):
    n=os.path.basename(f); st=n[:-4]; raw=st in('ripples','wet_peron','wet_hall'); p={'compress/mode':0 if raw else 2,'compress/high_quality':'false' if raw else 'true','compress/normal_map':2,'compress/channel_pack':0,'mipmaps/generate':'false' if st.startswith('wet_') else 'true','mipmaps/limit':-1,'roughness/mode':1,'process/fix_alpha_border':'false','process/premult_alpha':'false','process/normal_map_invert_y':'false','process/hdr_as_srgb':'false','process/size_limit':0,'detect_3d/compress_to':0}
    if os.path.exists(f+'.import') and 'uid=' in open(f+'.import').read(): continue
    open(f+'.import','w').write(f'[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://lite/textures/{n}"\n\n[params]\n\n'+'\n'.join(f'{k}={v}' for k,v in p.items())+'\n')
