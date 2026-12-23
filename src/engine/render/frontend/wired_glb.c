// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#include "wired_glb.h"
#include <math.h>
#include <stdlib.h>
#include <string.h>
#define CGLTF_IMPLEMENTATION
#include "../../../libs/cgltf.h"

// Compile the existing decoder in C mode, without file or encoder APIs.
#define LODEPNG_NO_COMPILE_ENCODER
#define LODEPNG_NO_COMPILE_DISK
#define LODEPNG_NO_COMPILE_ANCILLARY_CHUNKS
#include "../../../libs/ktx-software/external/lodepng/lodepng.cpp"

_Static_assert(sizeof(wired_glb_vertex)==32, "canvas vertex layout");
_Static_assert(sizeof(wired_glb_mesh)==104, "mesh layout");

typedef struct {
    wired_glb library;
    void *bytes;
    cgltf_data *data;
    float durations[64];
    unsigned offsets[128];
} wired_glb_owner;

void wired_glb_free(wired_glb *g) {
    if (!g) return;
    wired_glb_owner *o=(wired_glb_owner *)g;
    cgltf_free(o->data);
    free(o->bytes);
    free(g->vertices);
    free(g->indices);
    free(g->meshes);
    free(g->palette);
    free(g->orm);
    free(o);
}

static int wired_glb_finite(const float *v, int n) {
    for (int i=0;i<n;i++) if (!(fabsf(v[i])<=1e6f)) return 0;
    return 1;
}

static int wired_glb_bounds(cgltf_data *d) {
    if (d->file_type!=cgltf_file_type_glb || !d->asset.version || strcmp(d->asset.version,"2.0") ||
        d->buffers_count!=1 || d->buffers[0].uri || !d->bin || d->buffers[0].size>d->bin_size ||
        d->extensions_required_count || d->nodes_count>1024 || d->skins_count>128 ||
        !d->meshes_count || d->meshes_count>128 || d->animations_count>64 ||
        d->accessors_count>4096 || d->buffer_views_count>4096) return 0;
    d->buffers[0].data=(void *)d->bin;
    for (size_t i=0;i<d->buffer_views_count;i++) {
        cgltf_buffer_view *b=d->buffer_views+i;
        if (b->buffer!=d->buffers || b->has_meshopt_compression || b->offset>d->buffers[0].size ||
            b->size>d->buffers[0].size-b->offset) return 0;
    }
    for (size_t i=0;i<d->accessors_count;i++) {
        cgltf_accessor *a=d->accessors+i;
        size_t unit=cgltf_component_size(a->component_type), stride=cgltf_calc_size(a->type,a->component_type);
        cgltf_buffer_view *b=a->buffer_view;
        if (!b || !unit || !stride || a->is_sparse || !a->count || a->stride!=stride ||
            a->offset>b->size || (b->offset+a->offset)%unit || a->count>(b->size-a->offset)/stride) return 0;
    }
    return cgltf_validate(d)==cgltf_result_success;
}

// The canvas uses one shared, linear ORM atlas for the entire library.
// Unmaterialed vertex-colour libraries get a single matte dielectric texel.
static int wired_glb_material(wired_glb *g, cgltf_data *d) {
    if (!d->materials_count) {
        g->width=g->height=1;
        g->orm=malloc(4);
        if (g->orm) memcpy(g->orm,(uint8_t[]){255,180,0,255},4);
        return g->orm!=NULL;
    }
    if (d->materials_count!=1 || d->textures_count!=1 || d->images_count!=1) return 0;
    cgltf_material *m=d->materials;
    cgltf_pbr_metallic_roughness *p=&m->pbr_metallic_roughness;
    cgltf_texture_view *mr=&p->metallic_roughness_texture, *ao=&m->occlusion_texture;
    cgltf_image *img=d->images;
    if (!m->has_pbr_metallic_roughness || p->base_color_texture.texture || m->normal_texture.texture ||
        m->alpha_mode!=cgltf_alpha_mode_opaque || mr->texture!=d->textures || ao->texture!=mr->texture ||
        mr->texcoord || ao->texcoord || mr->has_transform || ao->has_transform ||
        mr->texture->image!=img || img->uri || !img->buffer_view || !img->mime_type ||
        strcmp(img->mime_type,"image/png") || p->roughness_factor!=1 || p->metallic_factor!=1 ||
        ao->scale!=1) return 0;
    for (int i=0;i<4;i++) if (p->base_color_factor[i]!=1) return 0;
    const uint8_t *png=cgltf_buffer_view_data(img->buffer_view);
    size_t size=img->buffer_view->size;
    LodePNGState state;
    lodepng_state_init(&state);
    unsigned err=lodepng_inspect(&g->width,&g->height,&state,png,size);
    lodepng_state_cleanup(&state);
    return !err && g->width<=2048 && g->height<=2048 &&
        !lodepng_decode32(&g->orm,&g->width,&g->height,png,size);
}

static int wired_glb_tracks(wired_glb_owner *o) {
    cgltf_data *d=o->data;
    unsigned char paths[1024]={0};
    size_t keys=0;
    for (size_t i=0;i<d->animations_count;i++) {
        cgltf_animation *a=d->animations+i;
        if (!a->channels_count || a->channels_count>384) return 0;
        for (size_t j=0;j<a->channels_count;j++) {
            cgltf_animation_channel *c=a->channels+j;
            cgltf_animation_sampler *s=c->sampler;
            if (!c->target_node || c->target_node->has_matrix || c->target_node->mesh || !s ||
                (s->interpolation!=cgltf_interpolation_type_linear && s->interpolation!=cgltf_interpolation_type_step) ||
                (c->target_path!=cgltf_animation_path_type_translation &&
                 c->target_path!=cgltf_animation_path_type_rotation &&
                 c->target_path!=cgltf_animation_path_type_scale)) return 0;
            // Loops run concurrently. Reject competing writers to a TRS component.
            unsigned char *mask=paths+(c->target_node-d->nodes);
            if (*mask & (1u<<c->target_path)) return 0;
            *mask|=1u<<c->target_path;
            cgltf_accessor *t=s->input, *v=s->output;
            int rotation=c->target_path==cgltf_animation_path_type_rotation;
            if (!t || !v || t->type!=cgltf_type_scalar || t->component_type!=cgltf_component_type_r_32f ||
                v->component_type!=cgltf_component_type_r_32f || t->count!=v->count ||
                v->type!=(rotation?cgltf_type_vec4:cgltf_type_vec3) ||
                t->count>1000000-keys) return 0;
            keys+=t->count;
            float prev=-1;
            for (size_t k=0;k<t->count;k++) {
                float time, x[4];
                if (!cgltf_accessor_read_float(t,k,&time,1) || !(time>=0 && time>prev && time<=86400) ||
                    !cgltf_accessor_read_float(v,k,x,4) || !wired_glb_finite(x,rotation?4:3)) return 0;
                if (rotation && fabsf(x[0]*x[0]+x[1]*x[1]+x[2]*x[2]+x[3]*x[3]-1)>0.002f) return 0;
                prev=time;
            }
            o->durations[i]=fmaxf(o->durations[i],prev);
        }
    }
    return 1;
}

static void wired_glb_interpolate(cgltf_animation_channel *c, float time) {
    cgltf_animation_sampler *s=c->sampler;
    const float *times=(const float *)(cgltf_buffer_view_data(s->input->buffer_view)+s->input->offset);
    size_t lo=0, hi=s->input->count;
    while (hi-lo>1) {
        size_t mid=(lo+hi)/2;
        if (times[mid]<=time) lo=mid;
        else hi=mid;
    }
    int n=c->target_path==cgltf_animation_path_type_rotation?4:3;
    float *dst=n==4 ? c->target_node->rotation :
        c->target_path==cgltf_animation_path_type_translation ? c->target_node->translation : c->target_node->scale;
    cgltf_accessor_read_float(s->output,lo,dst,n);
    if (s->interpolation==cgltf_interpolation_type_step || hi==s->input->count || time<=times[lo]) return;
    float b[4], u=(time-times[lo])/(times[hi]-times[lo]);
    cgltf_accessor_read_float(s->output,hi,b,n);
    float left=1-u,right=u;
    if (n==4) {
        float dot=0;
        for (int i=0;i<4;i++) dot+=dst[i]*b[i];
        if (dot<0) { dot=-dot; for (int i=0;i<4;i++) b[i]=-b[i]; }
        if (dot<.9995f) {
            float theta=acosf(dot);
            left=sinf((1-u)*theta)/sinf(theta);
            right=sinf(u*theta)/sinf(theta);
        }
    }
    float norm=0;
    for (int i=0;i<n;i++) { dst[i]=left*dst[i]+right*b[i]; norm+=dst[i]*dst[i]; }
    if (n==4) for (int i=0;i<4;i++) dst[i]/=sqrtf(norm);
}

int wired_glb_sample(wired_glb *g, float seconds) {
    if (!g || !isfinite(seconds) || seconds<0) return 0;
    wired_glb_owner *o=(wired_glb_owner *)g;
    cgltf_data *d=o->data;
    for (size_t i=0;i<d->animations_count;i++) {
        cgltf_animation *a=d->animations+i;
        float time=o->durations[i]>0 ? fmodf(seconds,o->durations[i]) : 0;
        for (size_t j=0;j<a->channels_count;j++) wired_glb_interpolate(a->channels+j,time);
    }
    for (size_t i=0;i<d->skins_count;i++) {
        cgltf_skin *skin=d->skins+i;
        for (size_t j=0;j<skin->joints_count;j++) {
            float world[16], inverse[16];
            cgltf_node_transform_world(skin->joints[j],world);
            if (!cgltf_accessor_read_float(skin->inverse_bind_matrices,j,inverse,16)) return 0;
            float *m=g->palette+16*(o->offsets[i]+j);
            for (int col=0;col<4;col++) for (int row=0;row<4;row++) {
                float value=0;
                for (int k=0;k<4;k++) value+=world[4*k+row]*inverse[4*col+k];
                m[4*col+row]=value;
            }
            if (!wired_glb_finite(m,16)) return 0;
        }
    }
    return 1;
}

static int wired_glb_influences(wired_glb_vertex *out, const cgltf_accessor *joints,
        const cgltf_accessor *weights, size_t index, size_t limit, unsigned base) {
    unsigned ids[4];
    float w[4];
    if (!cgltf_accessor_read_uint(joints,index,ids,4) || !cgltf_accessor_read_float(weights,index,w,4)) return 0;
    int largest=0, sum=0;
    for (int k=0;k<4;k++) {
        if (ids[k]>=limit || !(w[k]>=0 && w[k]<=1)) return 0;
        if (w[k]>w[largest]) largest=k;
        out->joints[k]=(uint8_t)(base+ids[k]);
        out->weights[k]=(uint8_t)lroundf(w[k]*255);
        sum+=out->weights[k];
    }
    if (sum<253 || sum>257) return 0;
    out->weights[largest]+=255-sum;
    return 1;
}

static int wired_glb_geometry(wired_glb_owner *o) {
    wired_glb *g=&o->library;
    cgltf_data *d=o->data;
    g->matrix_count=1;
    for (size_t i=0;i<d->skins_count;i++) {
        cgltf_skin *s=d->skins+i;
        const cgltf_accessor *ibm=s->inverse_bind_matrices;
        if (!s->joints_count || s->joints_count>128 || g->matrix_count+s->joints_count>256 ||
            !ibm || ibm->count!=s->joints_count || ibm->type!=cgltf_type_mat4 ||
            ibm->component_type!=cgltf_component_type_r_32f) return 0;
        o->offsets[i]=g->matrix_count;
        g->matrix_count+=(uint32_t)s->joints_count;
    }
    g->palette=calloc(g->matrix_count,16*sizeof(float));
    if (!g->palette) return 0;
    for (int i=0;i<4;i++) g->palette[i*5]=1;
    g->mesh_count=(uint32_t)d->meshes_count;
    g->meshes=calloc(g->mesh_count,sizeof(*g->meshes));
    if (!g->meshes) return 0;
    for (size_t i=0;i<d->meshes_count;i++) {
        cgltf_mesh *mesh=d->meshes+i;
        wired_glb_mesh *m=g->meshes+i;
        if (!mesh->name || !*mesh->name || strlen(mesh->name)>=sizeof(m->name) || mesh->primitives_count!=1) return 0;
        for (size_t j=0;j<i;j++) if (!strcmp(mesh->name,g->meshes[j].name)) return 0;
        strcpy(m->name,mesh->name);
        cgltf_primitive *p=mesh->primitives;
        const cgltf_accessor *pos=cgltf_find_accessor(p,cgltf_attribute_type_position,0);
        if (p->type!=cgltf_primitive_type_triangles || p->targets_count || !pos || pos->type!=cgltf_type_vec3 ||
            pos->component_type!=cgltf_component_type_r_32f || pos->count>65536 ||
            !p->indices || p->indices->count%3 || p->indices->component_type!=cgltf_component_type_r_16u ||
            pos->count>500000-g->vertex_count || p->indices->count>1500000-g->index_count) return 0;
        m->first=g->index_count;
        m->count=(uint32_t)p->indices->count;
        g->vertex_count+=(uint32_t)pos->count;
        g->index_count+=m->count;
    }
    g->vertices=calloc(g->vertex_count,sizeof(*g->vertices));
    g->indices=malloc(g->index_count*sizeof(*g->indices));
    if (!g->vertices || !g->indices) return 0;
    uint32_t base=0;
    for (size_t i=0;i<d->meshes_count;i++) {
        const cgltf_node *node=NULL;
        for (size_t j=0;j<d->nodes_count;j++) if (d->nodes[j].mesh==d->meshes+i) {
            if (node) return 0;
            node=d->nodes+j;
        }
        if (!node || node->parent || node->has_matrix || node->has_translation ||
            node->has_rotation || node->has_scale) return 0;
        const cgltf_skin *skin=node->skin;
        const cgltf_primitive *p=node->mesh->primitives;
        const cgltf_accessor *pos=cgltf_find_accessor(p,cgltf_attribute_type_position,0);
        const cgltf_accessor *rgb=cgltf_find_accessor(p,cgltf_attribute_type_color,0);
        const cgltf_accessor *uv=cgltf_find_accessor(p,cgltf_attribute_type_texcoord,0);
        const cgltf_accessor *joints=cgltf_find_accessor(p,cgltf_attribute_type_joints,0);
        const cgltf_accessor *weights=cgltf_find_accessor(p,cgltf_attribute_type_weights,0);
        if (!rgb || rgb->type!=cgltf_type_vec4 || rgb->component_type!=cgltf_component_type_r_8u || !rgb->normalized ||
            (d->materials_count && (!uv || p->material!=d->materials)) ||
            (uv && (uv->type!=cgltf_type_vec2 || uv->component_type!=cgltf_component_type_r_32f)) ||
            !!skin!=!!joints || !!skin!=!!weights || cgltf_find_accessor(p,cgltf_attribute_type_joints,1)) return 0;
        if (skin && (joints->type!=cgltf_type_vec4 || weights->type!=cgltf_type_vec4 ||
            (joints->component_type!=cgltf_component_type_r_8u && joints->component_type!=cgltf_component_type_r_16u) ||
            !(weights->component_type==cgltf_component_type_r_32f ||
              (weights->normalized && (weights->component_type==cgltf_component_type_r_8u ||
                                        weights->component_type==cgltf_component_type_r_16u))))) return 0;
        for (size_t j=0;j<pos->count;j++) {
            wired_glb_vertex *v=g->vertices+base+j;
            if (!cgltf_accessor_read_float(pos,j,v->position,3) || !wired_glb_finite(v->position,3) ||
                (uv && (!cgltf_accessor_read_float(uv,j,v->uv,2) || !wired_glb_finite(v->uv,2)))) return 0;
            memcpy(v->color,cgltf_buffer_view_data(rgb->buffer_view)+rgb->offset+j*4,4);
            if (skin) {
                if (!wired_glb_influences(v,joints,weights,j,skin->joints_count,o->offsets[skin-d->skins])) return 0;
            } else v->weights[0]=255;
        }
        for (size_t j=0;j<p->indices->count;j++) {
            size_t k=cgltf_accessor_read_index(p->indices,j);
            if (k>=pos->count) return 0;
            g->indices[g->meshes[i].first+j]=base+(uint32_t)k;
        }
        base+=(uint32_t)pos->count;
    }
    return 1;
}

wired_glb *wired_glb_load(const void *bytes, uint32_t length) {
    if (!bytes || length<28 || length>16*1024*1024) return NULL;
    uint32_t header[5];
    memcpy(header,bytes,sizeof(header));
    if (header[0]!=0x46546c67 || header[1]!=2 || header[2]!=length ||
        header[3]>1024*1024 || header[3]%4 || header[3]>length-28 || header[4]!=0x4e4f534a) return NULL;
    wired_glb_owner *o=calloc(1,sizeof(*o));
    if (!o) return NULL;
    o->bytes=malloc(length);
    if (!o->bytes) { free(o); return NULL; }
    memcpy(o->bytes,bytes,length);
    cgltf_options opts={0};
    opts.type=cgltf_file_type_glb;
    if (cgltf_parse(&opts,o->bytes,length,&o->data)!=cgltf_result_success ||
        !wired_glb_bounds(o->data) || !wired_glb_material(&o->library,o->data) ||
        !wired_glb_geometry(o) || !wired_glb_tracks(o) || !wired_glb_sample(&o->library,0)) {
        wired_glb_free(&o->library);
        return NULL;
    }
    return &o->library;
}
