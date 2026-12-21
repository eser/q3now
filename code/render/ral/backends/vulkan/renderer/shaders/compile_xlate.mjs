#!/usr/bin/env node
// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
//
// Deterministic offline SPIR-V corpus translation. No runtime compiler path.

import { spawnSync } from 'node:child_process';
import {
	existsSync, mkdirSync, mkdtempSync, readFileSync,
	readdirSync, rmSync, writeFileSync,
} from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { ralShaderArtifactDigest } from './shader_artifact_catalog.mjs';

const HERE = dirname(fileURLToPath(import.meta.url));
const DEFAULT_SHADER_DATA = join(HERE, 'spirv', 'shader_data.c');
const DEFAULT_CATALOG = join(HERE, 'spirv', 'ral_shader_artifact_catalog.inc');
const DEFAULT_PORTABLE_MANIFEST = join(HERE, 'spirv', 'ral_shader_portable_manifest.json');
const TARGETS = ['msl', 'glsl460', 'wgsl'];

function hex64(value) { return value.toString(16).padStart(16, '0'); }
function digestJson(digest) { return { lane0: hex64(digest.lane0), lane1: hex64(digest.lane1) }; }
function digestExactHex(digest, lane0, lane1) {
	return hex64(digest.lane0) === lane0.toLowerCase().padStart(16, '0')
		&& hex64(digest.lane1) === lane1.toLowerCase().padStart(16, '0');
}

export function parseProvenanceCatalog(text) {
	const rows = [];
	const re = /RAL_SHADER_SPIRV_ARTIFACT\((\d+)u,\s*([A-Za-z_][A-Za-z0-9_]*),\s*(RAL_STAGE_(?:VERTEX|FRAGMENT|COMPUTE)),\s*(\d+)u,\s*0x([0-9a-fA-F]{16})ull,\s*0x([0-9a-fA-F]{16})ull,\s*0x([0-9a-fA-F]{16})ull,\s*0x([0-9a-fA-F]{16})ull\)/g;
	let match;
	while ((match = re.exec(text)) !== null) rows.push({
		ordinal: Number(match[1]), symbol: match[2], stage: match[3], byteCount: Number(match[4]),
		inputDigest: { lane0: match[5].toLowerCase(), lane1: match[6].toLowerCase() },
		artifactDigest: { lane0: match[7].toLowerCase(), lane1: match[8].toLowerCase() },
	});
	if (!rows.length || rows.length > 4096 || rows.some((row, i) => row.ordinal !== i)
			|| new Set(rows.map((row) => row.symbol)).size !== rows.length)
		throw new Error('invalid or noncanonical SPIR-V provenance catalog');
	return rows;
}

export function parseShaderData(text) {
	const blobs = [];
	const re = /const\s+unsigned\s+char\s+([A-Za-z_][A-Za-z0-9_]*)\s*\[\s*(\d+)\s*\]\s*=\s*\{([\s\S]*?)\}\s*;/g;
	let match;
	while ((match = re.exec(text)) !== null) {
		const bytes = Uint8Array.from(match[3].split(',').map((part) => part.trim())
			.filter(Boolean).map((part) => Number.parseInt(part, 16)));
		if (bytes.byteLength !== Number(match[2])) throw new Error(`SPIR-V byte count drift: ${match[1]}`);
		blobs.push({ symbol: match[1], bytes });
	}
	if (!blobs.length || blobs.length > 4096) throw new Error('invalid shader_data.c corpus');
	return blobs;
}

export function validateSourceCorpus(rows, blobs) {
	if (rows.length !== blobs.length) throw new Error('catalog/shader corpus count mismatch');
	return rows.map((row, i) => {
		const blob = blobs[i]; const digest = ralShaderArtifactDigest(blob.bytes);
		if (row.symbol !== blob.symbol || row.byteCount !== blob.bytes.byteLength
				|| !digestExactHex(digest, row.artifactDigest.lane0, row.artifactDigest.lane1))
			throw new Error(`catalog/shader corpus identity mismatch at ${i}`);
		return { ...row, bytes: blob.bytes };
	});
}

function parseTargets(value) {
	const targets = value.split(',');
	if (!targets.length || targets.some((target) => !TARGETS.includes(target))
			|| new Set(targets).size !== targets.length
			|| targets.some((target, index) => TARGETS.indexOf(target) <= (index ? TARGETS.indexOf(targets[index - 1]) : -1)))
		throw new Error('targets must be a unique canonical subset of msl,glsl460,wgsl');
	return targets;
}

function parseArgs(argv) {
	const options = { symbols: [], requireWgsl: false, check: false,
		targets: ['msl', 'glsl460'] };
	for (let i = 0; i < argv.length; ++i) {
		const arg = argv[i];
		if (arg === '--require-wgsl') options.requireWgsl = true;
		else if (arg === '--check') options.check = true;
else if (['--translator', '--shader-data', '--catalog', '--portable-manifest', '--reflection', '--output-dir', '--symbol', '--targets'].includes(arg)) {
			if (++i >= argv.length) throw new Error(`missing value for ${arg}`);
			const key = arg === '--output-dir' ? 'outputDir' : arg.slice(2).replace(/-([a-z])/g, (_, c) => c.toUpperCase());
			if (arg === '--symbol') options.symbols.push(argv[i]);
			else if (arg === '--targets') options.targets = parseTargets(argv[i]);
			else options[key] = argv[i];
		} else throw new Error(`unknown argument: ${arg}`);
	}
	if (!options.translator || !options.outputDir) throw new Error('--translator and --output-dir are required');
	if (options.requireWgsl && !options.targets.includes('wgsl'))
		options.targets = parseTargets([...options.targets, 'wgsl'].join(','));
	return options;
}

function digestHexExact(a, b) { return a?.lane0 === b?.lane0 && a?.lane1 === b?.lane1; }
function validatePortableManifest(text, source, requireFreshSource) {
	let manifest;
	try { manifest = JSON.parse(text); } catch { throw new Error('invalid portable manifest JSON'); }
	if (manifest.schemaVersion !== 1 || !Number.isSafeInteger(manifest.generation) || manifest.generation <= 0
			|| !Array.isArray(manifest.entries)
			|| manifest.sourceCount !== manifest.entries.length
			|| manifest.entries.length > source.length
			|| (requireFreshSource && manifest.entries.length !== source.length))
		throw new Error('portable manifest corpus mismatch');
	for (let i = 0; i < manifest.entries.length; ++i) {
		const row = source[i]; const entry = manifest.entries[i];
		if (entry.ordinal !== i || entry.symbol !== row.symbol || entry.stage !== row.stage
				|| (requireFreshSource && (!digestHexExact(entry.sourceDigest, row.inputDigest)
					|| entry.spirv?.byteCount !== row.byteCount
					|| !digestHexExact(entry.spirv?.digest, row.artifactDigest)))
				|| entry.reflection?.portable !== true
				|| !Array.isArray(entry.reflection?.loweringRequirements)
				|| entry.reflection.loweringRequirements.length !== 0
				|| entry.reflection.bindings?.some((binding) => String(binding.bindingClass).includes('UNRESOLVED'))
				|| entry.reflection.vertexInputs?.some((input) => !input.format))
			throw new Error(`portable manifest identity mismatch at ${i}`);
	}
	return { manifest, bytes: Buffer.from(text), digest: ralShaderArtifactDigest(Buffer.from(text)) };
}

// Node scripts are not directly executable on Windows. Keep the same
// argument boundaries for the JS fixture and the native translator.
function invokeTranslator(translator, args) {
	if (translator.endsWith('.mjs')) return spawnSync(process.execPath, [translator, ...args], { encoding: 'utf8' });
	return spawnSync(translator, args, { encoding: 'utf8' });
}

export function translatorIdentity(translator) {
	const result = invokeTranslator(translator, ['--version']);
	if (result.error || result.status !== 0) throw new Error('translator identity query failed');
	const identity = result.stdout.trim();
	if (!/^wired-shader-xlate\/2 spirv-cross\/[0-9a-f]{40} naga\/30\.0\.0\+wired-portable-v1$/.test(identity))
		throw new Error(`invalid or unpinned translator identity: ${identity}`);
	return identity;
}

function glBindingNamespace(bindingClass) {
	if (bindingClass === 'RAL_SHADER_BIND_UNIFORM_BUFFER') return 'uniformBuffer';
	if (bindingClass === 'RAL_SHADER_BIND_STORAGE_BUFFER_READ'
			|| bindingClass === 'RAL_SHADER_BIND_STORAGE_BUFFER_READ_WRITE') return 'storageBuffer';
	if (bindingClass === 'RAL_SHADER_BIND_SAMPLED_TEXTURE') return 'sampledTexture';
	if (bindingClass === 'RAL_SHADER_BIND_STORAGE_TEXTURE_READ'
			|| bindingClass === 'RAL_SHADER_BIND_STORAGE_TEXTURE_WRITE') return 'storageTexture';
	if (bindingClass === 'RAL_SHADER_BIND_FILTERING_SAMPLER'
			|| bindingClass === 'RAL_SHADER_BIND_NONFILTERING_SAMPLER'
			|| bindingClass === 'RAL_SHADER_BIND_COMPARISON_SAMPLER') return 'sampler';
	throw new Error(`unsupported GLSL 4.60 binding class: ${bindingClass}`);
}

// Preserve the shared shadow math and scalar texel offsets. GL can read
// the resident depth attachment directly after switching framebuffers.
function lowerGlShadowAtlas(source) {
	const layout = ['../../../../core/ral_shadow_layout.h', '../../../opengl/ral_opengl_shadow_atlas.h']
		.map(path => readFileSync(join(HERE, path), 'utf8').replaceAll('\r\n', '\n')).join('\n');
	source = source.replace(/pointDepth\.data\[([^\]]+)\]/g, 'wired_gl_shadow_depth($1)')
		.replace(/    float data\[\];\n} pointDepth;/, `} pointDepth;
${layout}
layout(binding = WIRED_GL_SHADOW_UNIT) uniform sampler2D wiredShadowAtlas;
float wired_gl_shadow_depth(uint i)
{
    return texelFetch(wiredShadowAtlas, ivec2(WIRED_GL_SHADOW_X(i), WIRED_GL_SHADOW_Y(i)), 0).r;
}`);
	if (!source.includes('uniform sampler2D wiredShadowAtlas;') || source.includes('pointDepth.data')
			|| source.split('wired_gl_shadow_depth(').length < 3)
		throw new Error('GLSL shadow atlas lowering failed');
	return source;
}

export function lowerGlsl460(bytes, portableEntry) {
	let source = Buffer.from(bytes).toString('utf8');
	const reflection = portableEntry?.reflection;
	if (!reflection || !Array.isArray(reflection.bindings) || !source.startsWith('#version 460\n'))
		throw new Error('GLSL 4.60 lowering requires exact portable reflection');
	const counters = new Map(); const bindings = new Map();
	const inline = reflection.inlineData?.byteSize > 0 ? reflection.inlineData : null;
	for (const binding of reflection.bindings) {
		const namespace = glBindingNamespace(binding.bindingClass);
		let index = counters.get(namespace) ?? 0;
		if (namespace === 'uniformBuffer' && inline && index === inline.webgpuUniformBinding) index++;
		bindings.set(`${binding.set}:${binding.binding}`, { ...binding, glBinding: index });
		counters.set(namespace, index + 1);
	}
	source = source.replace('#extension GL_EXT_nonuniform_qualifier : require\n', '');
	source = source.replace(/layout\(set = (\d+), binding = (\d+)([^)]*)\)([^\n]*)/g,
		(_match, set, binding, suffix, declaration) => {
			const mapped = bindings.get(`${set}:${binding}`);
			if (!mapped) throw new Error(`GLSL binding missing from portable reflection: ${set}:${binding}`);
			let lowered = declaration;
			if (mapped.arrayCount > 1) {
				const bounded = Math.min(mapped.arrayCount, 64);
				lowered = lowered.includes('[]')
					? lowered.replace('[]', `[${bounded}]`)
					: lowered.replace(/\[\d+\]/, `[${bounded}]`);
				if (!lowered.includes(`[${bounded}]`))
					throw new Error(`GLSL descriptor array lowering failed: ${set}:${binding}`);
			}
			return `layout(binding = ${mapped.glBinding}${suffix})${lowered}`;
		});
	if (inline) source = source.replace(/layout\(push_constant(?:,\s*std430)?\)/g,
		`layout(std140, binding = ${inline.webgpuUniformBinding})`);
	for (;;) {
		const lowered = source.replace(/nonuniformEXT\(([^()]+)\)/g, '($1)');
		if (lowered === source) break;
		source = lowered;
	}
	// Vulkan vertex built-ins: gl_VertexIndex already includes the base vertex (as gl_VertexID does in GL); gl_InstanceIndex includes the
	// base instance, which GL 4.6 core exposes separately as gl_BaseInstance.
	source = source.replace(/\bgl_VertexIndex\b/g, 'gl_VertexID')
		.replace(/\bgl_InstanceIndex\b/g, '(gl_InstanceID + gl_BaseInstance)');
	// OpenGL GLSL has no separate texture / sampler objects (the GL_KHR_vulkan_glsl `textureXD` + `sampler` types): every compute
	// input the OpenGL product samples is lowered to a combined sampler at the texture's binding (= its texture unit; the backend binds
	// texture units only, the sampling state is the texture's). Exact per module: every listed texture, the sampler and each
	// constructor pair must be present, and no separate declaration may remain. No substitute texture or fallback shader.
	const computeSamplers = {
		lens_occlusion_comp_spv: { sampler: 'depthSampler', textures: [['depthTex', 'texture2D', 'sampler2D']] },
		hdr_histogram_comp_spv: { sampler: 'colorSampler', textures: [['colorImage', 'texture2D', 'sampler2D']] },
		source_sky_comp_spv: { sampler: 'authoredSampler', textures: ['authoredRt', 'authoredBk', 'authoredLf', 'authoredFt',
			'authoredUp', 'authoredDn'].map((name) => [name, 'texture2D', 'sampler2D']) },
		project_sky_sh_comp_spv: { sampler: 'srcSamp', textures: [['srcTex', 'texture2DArray', 'sampler2DArray']] },
		convolve_irradiance_comp_spv: { sampler: 'srcSamp', textures: [['srcTex', 'texture2DArray', 'sampler2DArray']] },
		prefilter_radiance_comp_spv: { sampler: 'srcSamp', textures: [['srcTex', 'texture2DArray', 'sampler2DArray']] },
		// TAA: the single (linear) sampler becomes a GL sampler object bound on every texture unit of the dispatch.
		temporal_bootstrap_aa_comp_spv: { sampler: 'nearestSampler',
			textures: ['currentColor', 'currentDeviceDepth'].map((name) => [name, 'texture2D', 'sampler2D']) },
		temporal_resolve_comp_spv: { sampler: 'nearestSampler',
			textures: ['currentColor', 'currentDeviceDepth', 'previousColor', 'previousLinearDepth', 'motionVelocity',
				'motionValidity'].map((name) => [name, 'texture2D', 'sampler2D']) },
	}[portableEntry.symbol];
	if (computeSamplers) {
		const { sampler: samplerName, textures } = computeSamplers;
		const samplerDecl = new RegExp(`layout\\(binding = \\d+\\) uniform sampler ${samplerName};\\n`);
		if (!samplerDecl.test(source))
			throw new Error(`GLSL compute combined-sampler lowering failed: ${portableEntry.symbol} (sampler ${samplerName})`);
		for (const [textureName, textureType, combinedType] of textures) {
			const decl = new RegExp(`layout\\(binding = (\\d+)\\) uniform ${textureType} ${textureName};`);
			const pair = `${combinedType}(${textureName}, ${samplerName})`;
			if (!decl.test(source) || !source.includes(pair))
				throw new Error(`GLSL compute combined-sampler lowering failed: ${portableEntry.symbol} (${textureName})`);
			source = source.replace(decl, (_m, binding) => `layout(binding = ${binding}) uniform ${combinedType} ${textureName};`)
				.replaceAll(pair, textureName);
		}
		source = source.replace(samplerDecl, '');
		if (/uniform (?:texture\w+|sampler) \w+;/.test(source))
			throw new Error(`GLSL compute combined-sampler lowering left a separate texture or sampler: ${portableEntry.symbol}`);
	}
	if (portableEntry.symbol === 'ral_opengl_product_frag_spv') {
		source = lowerGlShadowAtlas(source);
		const skyHelperSignature =
			'vec3 wired_sample_sky_radiance(texture2DArray skyTexture, sampler skySampler, vec3 direction, float lod)';
		if (source.includes(skyHelperSignature)) {
			source = source.replace(skyHelperSignature,
				'vec3 wired_sample_sky_radiance(sampler2DArray skyTexture, vec3 direction, float lod)')
				.replaceAll('sampler2DArray(skyTexture, skySampler)', 'skyTexture');
		}
		for (const [texture, sampler, binding, textureType, samplerType] of [
			['baseTexture', 'baseSampler', 0, 'texture2D', 'sampler2D'],
			['lightmapTexture', 'lightmapSampler', 1, 'texture2D', 'sampler2D'],
			['staticRadianceTexture', 'staticRadianceSampler', 2,
				'texture2DArray', 'sampler2DArray'],
			['staticDirectionTexture', 'staticDirectionSampler', 3,
				'texture2DArray', 'sampler2DArray'],
			['staticVisibilityTexture', 'staticVisibilitySampler', 4,
				'texture2DArray', 'sampler2DArray'],
			['physicalSkyTexture', 'physicalSkySampler', 5,
				'texture2D', 'sampler2D'],
			['currentSkyRadianceTexture', 'currentSkyRadianceSampler', 6,
				'texture2DArray', 'sampler2DArray'],
			['previousSkyRadianceTexture', 'previousSkyRadianceSampler', 7,
				'texture2DArray', 'sampler2DArray'],
		]) {
			const textureDecl = `layout(binding = ${binding}) uniform ${textureType} ${texture};`;
			const samplerDecl = `layout(binding = ${binding}) uniform sampler ${sampler};`;
			const constructor = `${samplerType}(${texture}, ${sampler})`;
			const pairedArgument = `${texture}, ${sampler}`;
			if (!source.includes(textureDecl) || !source.includes(samplerDecl)
					|| (!source.includes(constructor) && !source.includes(pairedArgument)))
				throw new Error(`GLSL product combined-sampler lowering failed: ${texture}`);
			source = source.replace(textureDecl,
				`layout(binding = ${binding}) uniform ${samplerType} ${texture};`)
				.replace(`${samplerDecl}\n`, '')
				.replaceAll(constructor, texture)
				.replaceAll(pairedArgument, texture);
		}
	}
	if (portableEntry.symbol === 'ral_sky_material_frag_spv') {
		const pairs = [...Array.from({length: 8}, (_, i) => [`stageImage${i}`, `stageSampler${i}`]),
			['outerImage', 'outerSampler'], ['physicalImage', 'physicalSampler']];
		for (const [binding, [texture, sampler]] of pairs.entries()) {
			const textureDecl = `layout(binding = ${binding}) uniform texture2D ${texture};`;
			const samplerDecl = `layout(binding = ${binding}) uniform sampler ${sampler};`;
			const pair = `sampler2D(${texture}, ${sampler})`;
			if (!source.includes(textureDecl) || !source.includes(samplerDecl) || !source.includes(pair))
				throw new Error(`GLSL sky combined-sampler lowering failed: ${texture}`);
			source = source.replace(textureDecl, `layout(binding = ${binding}) uniform sampler2D ${texture};`)
				.replace(`${samplerDecl}\n`, '').replaceAll(pair, texture);
		}
	}
	if (portableEntry.symbol === 'gamma_vert_spv')
		source = source.replaceAll('gl_VertexIndex', 'gl_VertexID');
	if (portableEntry.symbol === 'tonemap_tonemap_frag_spv' || /^smaa_(edge|blend|resolve)_(vert|frag)_spv$/.test(portableEntry.symbol)) {
		// Desktop GLSL specializes at program creation, not via Vulkan constant IDs (SMAA: the quality preset).
		source = source.replace(/layout\(constant_id = (\d+)\) const (float|int) (\w+) = ([^;]+);/g,
			(_match, id, type, name, value) => `#ifndef WIRED_SPEC_${id}\n#define WIRED_SPEC_${id} ${value}\n#endif\nconst ${type} ${name} = WIRED_SPEC_${id};`);
	}
	if (/layout\([^)]*set\s*=|push_constant|nonuniformEXT|GL_EXT_nonuniform_qualifier/.test(source))
		throw new Error('GLSL 4.60 lowering left Vulkan-only syntax');
	return Buffer.from(source);
}

function runTranslator(translator, item, portableEntry, workDir, targets, requireWgsl) {
	const spv = join(workDir, `${item.symbol}.spv`);
	writeFileSync(spv, item.bytes);
	const args = [...(requireWgsl ? ['--require-wgsl'] : []), '--targets', targets.join(','), spv, workDir];
	const result = invokeTranslator(translator, args);
	if (result.error || result.status !== 0)
		throw new Error(`translator failed for ${item.symbol}: ${result.stderr || result.stdout || result.error}`);
	const artifacts = [];
	for (const target of targets) {
		const path = join(workDir, `${item.symbol}.${target}`);
		if (!existsSync(path)) {
			throw new Error(`translator omitted required ${target}: ${item.symbol}`);
		}
		let bytes = readFileSync(path);
		if (!bytes.length) throw new Error(`translator emitted empty ${target}: ${item.symbol}`);
		if (target === 'glsl460') bytes = lowerGlsl460(bytes, portableEntry);
		if (target === 'wgsl') {
			// naga prints FLT_MAX (the finite() guards' bound) as the shortest round-trip decimal 3.4028235e38, which as an exact
			// decimal lies above FLT_MAX; Tint/Dawn then rejects the module ("value cannot be represented as 'f32'") and every
			// temporal shader fails to compile in Chrome. The hexadecimal literal is the same f32 bit pattern and is exact.
			const source = bytes.toString('utf8').replace(/[ \t]+$/gm, '')
				.replace(/\b340282350000000000000000000000000000000f\b/g, '0x1.fffffep+127f');
			bytes = Buffer.from(source);
		}
		artifacts.push({ target, bytes, digest: ralShaderArtifactDigest(bytes) });
	}
	return artifacts;
}

function renderTranslationCatalog(items, requiredTargets, toolchainIdentity, portable) {
	return JSON.stringify({
		schemaVersion: 2,
		toolchainIdentity,
		portableManifest: { schemaVersion: portable.manifest.schemaVersion,
			generation: portable.manifest.generation, byteCount: portable.bytes.byteLength,
			digest: digestJson(portable.digest) },
		requiredTargets,
		entries: items.map((item) => ({
			ordinal: item.ordinal, symbol: item.symbol, stage: item.stage,
			spirv: { byteCount: item.byteCount, digest: item.artifactDigest },
			artifacts: item.artifacts.map((artifact) => ({
				target: artifact.target, byteCount: artifact.bytes.byteLength,
				digest: digestJson(artifact.digest),
			})),
		})),
	}, null, 2) + '\n';
}

function compareOrWrite(outputDir, translated, catalogText, check) {
	const expected = new Map([['translation_catalog.json', Buffer.from(catalogText)]]);
	for (const item of translated) for (const artifact of item.artifacts)
		expected.set(`${item.symbol}.${artifact.target}`, Buffer.from(artifact.bytes));
	if (check) {
		if (!existsSync(outputDir)) throw new Error('translation output directory is missing');
		const actualNames = readdirSync(outputDir).sort();
		const expectedNames = [...expected.keys()].sort();
		if (JSON.stringify(actualNames) !== JSON.stringify(expectedNames)) throw new Error('translation output file set is stale');
		for (const [name, bytes] of expected) {
			const actual = readFileSync(join(outputDir, name));
			if (!actual.equals(bytes)) throw new Error(`stale translated artifact: ${name}`);
		}
		return;
	}
	mkdirSync(outputDir, { recursive: true });
	const extras = readdirSync(outputDir).filter((name) => !expected.has(name));
	if (extras.length) throw new Error(`unexpected files in output directory: ${extras.join(', ')}`);
	for (const [name, bytes] of expected) writeFileSync(join(outputDir, name), bytes);
}

export function runCorpus(options) {
	const rows = parseProvenanceCatalog(readFileSync(options.catalog ?? DEFAULT_CATALOG, 'utf8'));
	const blobs = parseShaderData(readFileSync(options.shaderData ?? DEFAULT_SHADER_DATA, 'utf8'));
	let items = validateSourceCorpus(rows, blobs);
	// A write-mode refresh intentionally permits the previous canonical
	// portable manifest as a bootstrap input: translate the new SPIR-V, refresh
	// reflection/portable metadata, then rerun this writer to seal its digest.
	// --check remains strict and rejects every stale source identity.
	const portable = validatePortableManifest(readFileSync(
		options.portableManifest ?? DEFAULT_PORTABLE_MANIFEST, 'utf8'), items,
		options.check);
	let bootstrapReflection = null;
	if (!options.check && options.reflection) {
		bootstrapReflection = JSON.parse(readFileSync(options.reflection, 'utf8'));
		if (bootstrapReflection.schemaVersion !== 1
				|| bootstrapReflection.entries.length !== items.length)
			throw new Error('invalid bootstrap reflection corpus');
	}
	if (options.symbols.length) {
		const wanted = new Set(options.symbols);
		items = items.filter((item) => wanted.delete(item.symbol));
		if (wanted.size) throw new Error(`unknown shader symbol: ${[...wanted].join(', ')}`);
	}
	const workDir = mkdtempSync(join(tmpdir(), 'wired-shader-xlate-'));
	try {
		const identity = translatorIdentity(options.translator);
		const translated = items.map((item) => {
			let portableEntry = portable.manifest.entries[item.ordinal];
			if (bootstrapReflection
					&& (!portableEntry || portableEntry.spirv.byteCount !== item.byteCount
						|| portableEntry.spirv.digest.lane0 !== item.artifactDigest.lane0
						|| portableEntry.spirv.digest.lane1 !== item.artifactDigest.lane1)) {
				const fresh = bootstrapReflection.entries[item.ordinal];
				if (!fresh || fresh.symbol !== item.symbol
						|| fresh.spirv.byteCount !== item.byteCount
						|| fresh.spirv.digest.lane0 !== item.artifactDigest.lane0
						|| fresh.spirv.digest.lane1 !== item.artifactDigest.lane1)
					throw new Error(`bootstrap reflection identity mismatch: ${item.symbol}`);
				if (!portableEntry) {
					// A newly appended shader has no previous resolved manifest row.  MSL/WGSL
					// bootstrap translation needs only its fresh reflection; the portable
					// manifest compiler resolves combined samplers and other lowering from
					// that WGSL before the canonical all-target translation pass.
					portableEntry = fresh;
					return {
						...item, artifacts: runTranslator(options.translator, item,
							portableEntry, workDir, options.targets, options.requireWgsl),
					};
				}
				// Preserve the already-ratified portability lowering (combined-sampler
				// splits, runtime-array counts, sampler kinds and dynamic offsets) while
				// refreshing numeric buffer sizes from the new reflection. Replacing the
				// resolved row with raw reflection here reintroduced *_UNRESOLVED classes
				// and made the documented write-mode bootstrap impossible.
				const reflection = structuredClone(portableEntry.reflection);
				const previousBindings = new Map(reflection.bindings.map((binding) =>
					[`${binding.set}:${binding.binding}`, binding]));
				reflection.bindings = fresh.reflection.bindings.map((updated) => {
					const previous = previousBindings.get(`${updated.set}:${updated.binding}`);
					if (!previous) {
						// MSL/WGSL translation does not consume portableEntry.  Permit a
						// changed shader to introduce unresolved bindings during that
						// bootstrap pass; compile_portable_manifest resolves them from the
						// freshly translated WGSL before the canonical all-target pass.
						// GLSL lowering does consume this reflection, so it remains strict.
						if ((String(updated.bindingClass).includes('UNRESOLVED')
								&& options.targets.includes('glsl460'))
								|| !Number.isInteger(updated.arrayCount) || updated.arrayCount <= 0)
							throw new Error(`new binding needs explicit portability lowering: ${item.symbol}:${updated.set}:${updated.binding}`);
						return structuredClone(updated);
					}
					return {
						...structuredClone(updated),
						bindingClass: previous.bindingClass,
						arrayCount: previous.arrayCount,
						dynamicOffset: previous.dynamicOffset,
					};
				});
				reflection.inlineData.byteSize = fresh.reflection.inlineData.byteSize;
				reflection.inlineData.stageFlags = fresh.reflection.inlineData.stageFlags;
				portableEntry = { ...fresh, reflection };
			}
			return {
			...item, artifacts: runTranslator(options.translator, item,
				portableEntry, workDir,
				options.targets, options.requireWgsl),
		}; });
		const catalogText = renderTranslationCatalog(translated, options.targets, identity, portable);
		compareOrWrite(resolve(options.outputDir), translated, catalogText, options.check);
		return translated.length;
	} finally { rmSync(workDir, { recursive: true, force: true }); }
}

if (process.argv[1] && pathToFileURL(resolve(process.argv[1])).href === import.meta.url) {
	try {
		const options = parseArgs(process.argv.slice(2));
		const count = runCorpus(options);
		console.log(`translated ${count} shader artifact(s); output ${options.check ? 'fresh' : 'written'}`);
	} catch (error) {
		console.error(`ERROR: ${error.message}`); process.exit(1);
	}
}
