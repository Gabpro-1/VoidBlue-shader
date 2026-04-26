// ============================== Step 1: Color Prep ============================== //
#if MC_VERSION >= 11300
    #if WATERCOLOR_MODE >= 2
        vec3 glColorM = glColor.rgb;

        #if WATERCOLOR_MODE >= 3
            glColorM.g = max(glColorM.g, 0.39);
        #endif

        #ifdef GBUFFERS_WATER
            translucentMultCalculated = true;
            translucentMult.rgb = normalize(sqrt2(glColor.rgb));
            translucentMult.g *= 0.88;
        #endif

        glColorM = sqrt1(glColorM) * vec3(1.0, 0.85, 0.8);
    #else
        vec3 glColorM = vec3(0.45, 0.75, 1.05);
    #endif

    #if WATER_STYLE < 3
        vec3 colorPM = pow2(colorP.rgb);
        color.rgb = colorPM * glColorM;
        color.rgb = sqrt(max(color.rgb, vec3(0.02)));
        color.rgb *= 1.25;
    #else
        vec3 colorPM = vec3(0.25);
        color.rgb = 0.4 * glColorM;
    #endif
#else
    #if WATER_STYLE < 3
        color.rgb = mix(color.rgb, vec3(GetLuminance(color.rgb)), 0.88);
        color.rgb = pow2(color.rgb) * vec3(2.3, 3.5, 3.1) * 0.9;
    #else
        color.rgb = vec3(0.13, 0.2, 0.27);
    #endif
#endif

#ifdef WATERCOLOR_CHANGED
    color.rgb *= vec3(WATERCOLOR_RM, WATERCOLOR_GM, WATERCOLOR_BM);
#endif
// ============================== End of Step 1 ============================== //

#define PHYSICS_OCEAN_INJECTION
#if defined GENERATED_NORMALS && (WATER_STYLE >= 2 || defined PHYSICS_OCEAN) && !defined DH_WATER
    noGeneratedNormals = true;
#endif

#if defined GBUFFERS_WATER || defined DH_WATER
    lmCoordM.y = min(lmCoord.y * 1.07, 1.0);

    float fresnel2 = pow2(fresnel);
    float fresnel4 = pow2(fresnel2);

    // ============================== Step 2: Water Normals ============================== //
    reflectMult = 0.55;

    #define WATER_SPEED_MULT_M WATER_SPEED_MULT * 0.023
    float rawWind = frameTimeCounter * WATER_SPEED_MULT_M;
    vec2 wind = vec2(0.0, -rawWind);

    vec3 worldPos = playerPos + cameraPosition;
    vec2 waterPos = 0.032 * (worldPos.xz + worldPos.y * 2.0);

    vec3 normalMap = vec3(0.0, 0.0, 1.0);

    vec2 normalMed = texture2D(gaux4, waterPos + wind).rg - 0.5;
    vec2 normalSmall = texture2D(gaux4, waterPos * 4.0 - 2.0 * wind).rg - 0.5;
    vec2 normalBig = texture2D(gaux4, waterPos * 0.25 - 0.5 * wind).rg - 0.5;

    normalMap.xy = normalMed * WATER_BUMP_MED + normalSmall * WATER_BUMP_SMALL + normalBig * WATER_BUMP_BIG;
    normalMap.xy *= 6.2 * (1.0 - 0.7 * fresnel) * WATER_BUMPINESS * 0.8;
    normalMap.xy *= 0.03 * lmCoordM.y + 0.01;

    normalMap.z = sqrt(max(1.0 - (pow2(normalMap.x) + pow2(normalMap.y)), 0.0));
    normalM = clamp(normalize(normalMap * tbnMatrix), vec3(-1.0), vec3(1.0));
    // ============================== End of Step 2 ============================== //

    // ============================== Step 3: Water Material ============================== //
    float noise = texture2DLod(noisetex, (waterPos + wind) * 0.25, 0.0).g;
    noise = (noise - 0.5) * 0.18;

    color.rgb = pow(color.rgb, vec3(0.92 + noise));
    color.rgb = max(color.rgb, vec3(0.035));

    float lightScatter = max(dot(normalM, lightVec), 0.0);
    lightScatter = pow(lightScatter, 1.35);

    color.rgb += vec3(0.035, 0.075, 0.12) * lightScatter;
    color.rgb += vec3(0.01, 0.02, 0.035);

    float waterFog = max0(1.0 - exp(lViewPos * 0.045));
    color.a *= 0.32 + 0.68 * waterFog;
    // ============================== End of Step 3 ============================== //

    // ================= Depth Color System =================

    // controla até onde é considerado "raso"
    float shallowDepth = 3.0;

    // calcula fator de profundidade (0 = raso, 1 = fundo)
    float depthFactor = clamp(lViewPos / shallowDepth, 0.0, 1.0);

    // suaviza a transição (fica mais bonito)
    depthFactor = pow(depthFactor, 1.2);

    // cores
    vec3 shallowColor = vec3(0.3, 0.65, 1.0);
    vec3 deepColor    = vec3(0.06, 0.12, 0.22);
    // mistura com base na profundidade
    color.rgb = mix(shallowColor, deepColor, depthFactor) * color.rgb;

    // ================= End =================

    // ============================== Step 4: Final ============================== //
    reflectMult *= 0.55 + 0.45 * NdotUmax0;

    smoothnessG = 0.72;

    highlightMult = 0.25 + 0.75 * fresnel2;
    // ============================== End ============================== //
#endif