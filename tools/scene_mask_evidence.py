"""Private optional proof for a loose mask and candidate DDS. Never invent colors or infer a collision rule."""
import hashlib, struct
from pathlib import Path

def match(mask,dds):
    """Return evidence + a DDS RGBA image only on a unique complex alpha silhouette match.
    This does not prove original render ordering, semi-transparent opacity logic, or mask semantics.
    """
    try:import numpy as np;from PIL import Image
    except ImportError:return {"state":"optional_imaging_dependencies_missing"},None
    size=dds.stat().st_size;mbytes=mask.stat().st_size
    if size>32<<20 or mbytes>2<<20 or size<128:return {"state":"unsupported_sizes"},None
    with dds.open('rb') as f:h=f.read(128)
    if h[:4]!=b'DDS ' or struct.unpack_from('<I',h,4)[0]!=124:return {"state":"bad_dds_header"},None
    height,width=struct.unpack_from('<2I',h,12)
    if not (8<=width<=4096 and 8<=height<=4096 and width%8==0 and width*height<=4_194_304):return {"state":"unsupported_dimensions"},None
    if mbytes!=width//8*height:return {"state":"not_one_bit_per_pixel","size":[width,height],"mask_bytes":mbytes},None
    raw=mask.read_bytes(); data=dds.read_bytes()
    if len(raw)!=mbytes or len(data)!=size:return {"state":"files_changed"},None
    import io
    try:
        with Image.open(io.BytesIO(data)) as im:
            if im.format!='DDS' or im.size!=(width,height):return {"state":"unreadable_dds"},None
            rgba=im.convert('RGBA')
    except (OSError,ValueError,NotImplementedError):return {"state":"unreadable_dds"},None
    alpha=np.asarray(rgba.getchannel('A')); n=width*height
    minclass=max(64,round(n*.02)); meta={"size":[width,height],"mask_sha256":hashlib.sha256(raw).hexdigest(),"dds_sha256":hashlib.sha256(data).hexdigest()}
    levels=[]
    for cutoff in (1,32,64,128,192,224,255):
        a=alpha>=cutoff; positive=int(a.sum())
        if min(positive,n-positive)<minclass:continue
        if int(np.count_nonzero(a[1:,:]!=a[:-1,:]))<32 or int(np.count_nonzero(a[:,1:]!=a[:,:-1]))<32:continue
        if not any(np.array_equal(a,v) for _,v in levels):levels.append((cutoff,a))
    if not levels:return {**meta,"state":"dds_alpha_not_discriminating"},None
    # Compare the WHOLE silhouette, equally weighting foreground and background. No shifts, no cropping,
    # no shape fitting, and no resampling are permitted. Distinct orientations must be separable.
    ranked=[]
    packed=np.frombuffer(raw,dtype=np.uint8).reshape(height,-1)
    for order in ('big','little'):
        bits=np.unpackbits(packed,axis=1,bitorder=order).astype(bool)
        count=int(bits.sum())
        if min(count,n-count)<minclass:return {**meta,"state":"mask_not_discriminating"},None
        for fy in (False,True):
            for fx in (False,True):
                v=bits[::-1 if fy else 1,::-1 if fx else 1]
                for inv in (False,True):
                    b=np.logical_not(v) if inv else v
                    best=(-1.,0,0)
                    for cutoff,a in levels:
                        pos=int(a.sum());tp=int(np.count_nonzero(a & b));tn=int(np.count_nonzero(~a & ~b))
                        score=min(tp/pos,tn/(n-pos),tp/max(1,int(b.sum())),tn/max(1,n-int(b.sum())))
                        if score>best[0]:best=(score,cutoff,n-tp-tn)
                    ranked.append((*best,order,fx,fy,inv))
    ranked.sort(reverse=True);x,y=ranked[:2]
    evidence={**meta,"worst_class_agreement":round(x[0],6),"next_orientation":round(y[0],6),"mismatch_pixels":x[2],"alpha_threshold":x[1],"bit_order":x[3],"flip_x":x[4],"flip_y":x[5],"inverted":x[6]}
    if x[0]<.995:return {**evidence,"state":"silhouette_mismatch"},None
    if x[0]-y[0]<.015:return {**evidence,"state":"orientation_ambiguous"},None
    return {**evidence,"state":"verified_local_silhouette_candidate"},rgba
