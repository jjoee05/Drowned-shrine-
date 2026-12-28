cbuffer Cam : register(b0) { float4x4 vp; }
cbuffer Obj : register(b1) { float4 pos; float4 size; float4 color; }
struct V { float4 p : SV_Position; float3 w : W; float3 n : N; };
V vs(float3 p : POSITION, float3 n : NORMAL) { V o; o.w = p * size.xyz + pos.xyz; o.n = n; o.p = mul(vp, float4(o.w, 1)); return o; }
float4 ps(V i) : SV_Target {
  float l = saturate(dot(normalize(i.n), normalize(float3(.45, .8, -.4)))); float3 c = color.rgb * (.28 + .85 * l);
  if (size.w > 0) { float2 g = abs(frac(i.w.xz * .5) - .5); c *= (max(g.x, g.y) > .485) ? 1.6 : 1; }
  return float4(c + color.rgb * color.a, 1);
}
