// The smallest native Xbox test: two blocks, two pads, one swap button and a speed counter. No browser, no engine.
#include <winrt/base.h>
#include <winrt/Windows.Foundation.Collections.h>
#include <winrt/Windows.ApplicationModel.Core.h>
#include <winrt/Windows.ApplicationModel.Activation.h>
#include <winrt/Windows.Gaming.Input.h>
#include <winrt/Windows.Storage.h>
#include <winrt/Windows.System.h>
#include <winrt/Windows.UI.Core.h>
#include <winrt/Windows.UI.ViewManagement.h>
#include <d3d11_1.h>
#include <d2d1_1.h>
#include <dwrite.h>
#include <dxgi1_3.h>
#include <DirectXMath.h>
#include <cstdio>
#include <cmath>
#include <algorithm>
#include <vector>
#include <string>
#include "vs.h"
#include "ps.h"
using namespace winrt; using namespace Windows::ApplicationModel::Core; using namespace Windows::ApplicationModel::Activation; using namespace Windows::UI::Core; using namespace Windows::Gaming::Input; using namespace DirectX;
struct Obj { XMFLOAT4 pos, size, color; };
struct App : implements<App, IFrameworkViewSource, IFrameworkView> {
  com_ptr<ID3D11Device> dev; com_ptr<ID3D11DeviceContext> ctx; com_ptr<IDXGISwapChain1> chain; com_ptr<ID3D11Texture2D> back, color, depth; com_ptr<ID3D11RenderTargetView> rtv; com_ptr<ID3D11DepthStencilView> dsv;
  com_ptr<ID3D11VertexShader> vs; com_ptr<ID3D11PixelShader> ps; com_ptr<ID3D11InputLayout> layout; com_ptr<ID3D11Buffer> vb, cam, obj; com_ptr<ID3D11RasterizerState> rs;
  com_ptr<ID2D1DeviceContext> d2; com_ptr<ID2D1SolidColorBrush> brush; com_ptr<IDWriteTextFormat> big, small_; com_ptr<ID2D1Bitmap1> target;
  static constexpr UINT W = 1920, H = 1080; std::wstring gpu = L"?"; double boot = 0; LARGE_INTEGER freq{}, t0{};
  XMFLOAT2 p[2] = { { -5, 0 }, { 5, 0 } }; bool was[2]{}; float cool[2]{}, flash = 0; int extra = 0, swaps = 0; bool pressedOnce = false;
  double now() { LARGE_INTEGER t; QueryPerformanceCounter(&t); return double(t.QuadPart - t0.QuadPart) / freq.QuadPart; }
  IFrameworkView CreateView() { return *this; }
  void Initialize(CoreApplicationView const& v) { QueryPerformanceFrequency(&freq); QueryPerformanceCounter(&t0); v.Activated([](auto&&, auto&&) { CoreWindow::GetForCurrentThread().Activate(); }); }
  void Load(hstring const&) {} void Uninitialize() {}
  void SetWindow(CoreWindow const& w) {
    try { Windows::UI::ViewManagement::ApplicationView::GetForCurrentView().SetDesiredBoundsMode(Windows::UI::ViewManagement::ApplicationViewBoundsMode::UseCoreWindow); } catch (...) {}
    SystemNavigationManager::GetForCurrentView().BackRequested([](auto&&, BackRequestedEventArgs const& e) { e.Handled(true); });
    D3D_FEATURE_LEVEL want[] = { D3D_FEATURE_LEVEL_11_1, D3D_FEATURE_LEVEL_11_0, D3D_FEATURE_LEVEL_10_1, D3D_FEATURE_LEVEL_10_0 }, got{};
    if (FAILED(D3D11CreateDevice(nullptr, D3D_DRIVER_TYPE_HARDWARE, nullptr, D3D11_CREATE_DEVICE_BGRA_SUPPORT, want, 4, D3D11_SDK_VERSION, dev.put(), &got, ctx.put()))) { dev = nullptr; ctx = nullptr; check_hresult(D3D11CreateDevice(nullptr, D3D_DRIVER_TYPE_WARP, nullptr, D3D11_CREATE_DEVICE_BGRA_SUPPORT, want, 4, D3D11_SDK_VERSION, dev.put(), &got, ctx.put())); }
    auto dx = dev.as<IDXGIDevice>(); com_ptr<IDXGIAdapter> ad; check_hresult(dx->GetAdapter(ad.put())); DXGI_ADAPTER_DESC ds; ad->GetDesc(&ds); wchar_t b[200]; swprintf_s(b, L"%.60s  level %x", ds.Description, (int)got); gpu = b;
    com_ptr<IDXGIFactory2> fac; check_hresult(ad->GetParent(IID_PPV_ARGS(fac.put())));
    DXGI_SWAP_CHAIN_DESC1 sd{}; sd.Width = W; sd.Height = H; sd.Format = DXGI_FORMAT_B8G8R8A8_UNORM; sd.SampleDesc.Count = 1; sd.BufferUsage = DXGI_USAGE_RENDER_TARGET_OUTPUT; sd.BufferCount = 2; sd.SwapEffect = DXGI_SWAP_EFFECT_FLIP_SEQUENTIAL; sd.Scaling = DXGI_SCALING_STRETCH;
    check_hresult(fac->CreateSwapChainForCoreWindow(dev.get(), winrt::get_unknown(w), &sd, nullptr, chain.put())); check_hresult(chain->GetBuffer(0, IID_PPV_ARGS(back.put())));
    D3D11_TEXTURE2D_DESC td{}; td.Width = W; td.Height = H; td.MipLevels = td.ArraySize = 1; td.SampleDesc.Count = 4; td.Format = DXGI_FORMAT_B8G8R8A8_UNORM; td.BindFlags = D3D11_BIND_RENDER_TARGET; check_hresult(dev->CreateTexture2D(&td, nullptr, color.put())); td.Format = DXGI_FORMAT_D32_FLOAT; td.BindFlags = D3D11_BIND_DEPTH_STENCIL; check_hresult(dev->CreateTexture2D(&td, nullptr, depth.put()));
    check_hresult(dev->CreateRenderTargetView(color.get(), nullptr, rtv.put())); check_hresult(dev->CreateDepthStencilView(depth.get(), nullptr, dsv.put()));
    check_hresult(dev->CreateVertexShader(g_vs, sizeof(g_vs), nullptr, vs.put())); check_hresult(dev->CreatePixelShader(g_ps, sizeof(g_ps), nullptr, ps.put()));
    D3D11_INPUT_ELEMENT_DESC el[] = { { "POSITION", 0, DXGI_FORMAT_R32G32B32_FLOAT, 0, 0, D3D11_INPUT_PER_VERTEX_DATA, 0 }, { "NORMAL", 0, DXGI_FORMAT_R32G32B32_FLOAT, 0, 12, D3D11_INPUT_PER_VERTEX_DATA, 0 } }; check_hresult(dev->CreateInputLayout(el, 2, g_vs, sizeof(g_vs), layout.put()));
    std::vector<float> v; for (int a = 0; a < 3; a++) for (int s = -1; s <= 1; s += 2) { float q[4][2] = { { -.5f, -.5f }, { .5f, -.5f }, { .5f, .5f }, { -.5f, .5f } }; for (int i : { 0, 1, 2, 0, 2, 3 }) { float c[3]{}, n[3]{}; c[a] = s * .5f; c[(a + 1) % 3] = q[i][0]; c[(a + 2) % 3] = q[i][1]; n[a] = (float)s; v.insert(v.end(), { c[0], c[1], c[2], n[0], n[1], n[2] }); } }
    D3D11_BUFFER_DESC bd{ (UINT)(v.size() * 4), D3D11_USAGE_IMMUTABLE, D3D11_BIND_VERTEX_BUFFER }; D3D11_SUBRESOURCE_DATA in{ v.data() }; check_hresult(dev->CreateBuffer(&bd, &in, vb.put()));
    D3D11_BUFFER_DESC cb{ 64, D3D11_USAGE_DYNAMIC, D3D11_BIND_CONSTANT_BUFFER, D3D11_CPU_ACCESS_WRITE }; check_hresult(dev->CreateBuffer(&cb, nullptr, cam.put())); cb.ByteWidth = sizeof(Obj); check_hresult(dev->CreateBuffer(&cb, nullptr, obj.put()));
    D3D11_RASTERIZER_DESC rd{}; rd.FillMode = D3D11_FILL_SOLID; rd.CullMode = D3D11_CULL_NONE; rd.DepthClipEnable = TRUE; rd.MultisampleEnable = TRUE; check_hresult(dev->CreateRasterizerState(&rd, rs.put()));
    com_ptr<ID2D1Factory1> df; check_hresult(D2D1CreateFactory(D2D1_FACTORY_TYPE_SINGLE_THREADED, __uuidof(ID2D1Factory1), nullptr, df.put_void())); com_ptr<ID2D1Device> dd; check_hresult(df->CreateDevice(dx.get(), dd.put())); check_hresult(dd->CreateDeviceContext(D2D1_DEVICE_CONTEXT_OPTIONS_NONE, d2.put()));
    check_hresult(d2->CreateBitmapFromDxgiSurface(back.as<IDXGISurface>().get(), D2D1::BitmapProperties1(D2D1_BITMAP_OPTIONS_TARGET | D2D1_BITMAP_OPTIONS_CANNOT_DRAW, D2D1::PixelFormat(DXGI_FORMAT_B8G8R8A8_UNORM, D2D1_ALPHA_MODE_IGNORE)), target.put())); d2->SetTarget(target.get()); check_hresult(d2->CreateSolidColorBrush(D2D1::ColorF(1, 1, 1), brush.put()));
    com_ptr<IDWriteFactory> wf; check_hresult(DWriteCreateFactory(DWRITE_FACTORY_TYPE_SHARED, __uuidof(IDWriteFactory), reinterpret_cast<::IUnknown**>(wf.put()))); check_hresult(wf->CreateTextFormat(L"Segoe UI", nullptr, DWRITE_FONT_WEIGHT_BOLD, DWRITE_FONT_STYLE_NORMAL, DWRITE_FONT_STRETCH_NORMAL, 84, L"en", big.put())); check_hresult(wf->CreateTextFormat(L"Segoe UI", nullptr, DWRITE_FONT_WEIGHT_NORMAL, DWRITE_FONT_STYLE_NORMAL, DWRITE_FONT_STRETCH_NORMAL, 34, L"en", small_.put()));
  }
  void box(XMFLOAT4 pos, XMFLOAT4 size, XMFLOAT4 col) { D3D11_MAPPED_SUBRESOURCE m; ctx->Map(obj.get(), 0, D3D11_MAP_WRITE_DISCARD, 0, &m); *(Obj*)m.pData = { pos, size, col }; ctx->Unmap(obj.get(), 0); ctx->Draw(36, 0); }
  void text(IDWriteTextFormat* f, float x, float y, std::wstring const& s, D2D1_COLOR_F c) { brush->SetColor(c); d2->DrawText(s.c_str(), (UINT32)s.size(), f, D2D1::RectF(x, y, W - 80.f, y + 300), brush.get()); }
  void log(std::string const& s) { try { auto path = Windows::Storage::ApplicationData::Current().LocalFolder().Path() + L"\\log.txt"; FILE* f; if (!_wfopen_s(&f, path.c_str(), L"wb")) { fwrite(s.data(), 1, s.size(), f); fclose(f); } } catch (...) {} }
  void Run() {
    double last = now(), sum = 0, work = 0, cpu = 0; int n = 0, fps = 0; float worst = 0, low = 0; boot = last; int frame = 0;
    for (;;) {
      CoreWindow::GetForCurrentThread().Dispatcher().ProcessEvents(CoreProcessEventsOption::ProcessAllIfPresent);
      double t = now(); float dt = (float)(std::min)(t - last, .05); worst = (std::max)(worst, (float)(t - last)); last = t; sum += dt; n++; frame++;
      if (sum >= .5) { fps = (int)std::lround(n / sum); low = worst * 1000; cpu = work / n * 1000; n = 0; sum = work = 0; worst = 0; if (frame > 30) { char b[400]; snprintf(b, sizeof b, "boot %.2f s\nfps %d\nboxes %d\ncpu ms %.2f\nslowest ms %.1f\ngpu %ls\n", boot, fps, extra, cpu, low, gpu.c_str()); log(b); } }
      auto pads = Gamepad::Gamepads(); int count = (std::min)(2, (int)pads.Size()); bool doSwap = false; flash = (std::max)(0.f, flash - dt * 4);
      for (int i = 0; i < 2; i++) { cool[i] = (std::max)(0.f, cool[i] - dt); if (i >= count) { p[i].x = (i ? 5 : -5) + sinf((float)t + i * 3) * 2; p[i].y = cosf((float)t * 1.3f + i) * 3; continue; } auto r = pads.GetAt(i).GetCurrentReading(); float x = (float)r.LeftThumbstickX, y = (float)r.LeftThumbstickY; if (x * x + y * y < .04f) x = y = 0; p[i].x = (std::clamp)(p[i].x + x * 9 * dt, -11.f, 11.f); p[i].y = (std::clamp)(p[i].y + y * 9 * dt, -5.5f, 5.5f);
        bool a = (uint32_t)(r.Buttons & GamepadButtons::A) != 0; if (a && !was[i] && cool[i] <= 0) { doSwap = true; cool[i] = 1; } was[i] = a; if (r.RightTrigger > .5) extra = (std::min)(60000, extra + 40); if (r.LeftTrigger > .5) extra = (std::max)(0, extra - 200); }
      if (doSwap) { std::swap(p[0], p[1]); flash = 1; swaps++; for (int i = 0; i < count; i++) { GamepadVibration v{}; v.LeftMotor = .6; pads.GetAt(i).Vibration(v); } } else if (flash < .3f) for (int i = 0; i < count; i++) pads.GetAt(i).Vibration({});
      // draw, every box sent on its own, because that is what slowed the last game down
      float clear[4] = { .035f + flash * .2f, .05f + flash * .2f, .09f + flash * .2f, 1 }; ID3D11RenderTargetView* rt[] = { rtv.get() }; ctx->OMSetRenderTargets(1, rt, dsv.get()); ctx->ClearRenderTargetView(rtv.get(), clear); ctx->ClearDepthStencilView(dsv.get(), D3D11_CLEAR_DEPTH, 1, 0); D3D11_VIEWPORT vpt{ 0, 0, (float)W, (float)H, 0, 1 }; ctx->RSSetViewports(1, &vpt); ctx->RSSetState(rs.get());
      XMMATRIX view = XMMatrixLookAtLH(XMVectorSet(0, 15, -13, 1), XMVectorSet(0, 0, -.6f, 1), XMVectorSet(0, 1, 0, 0)), proj = XMMatrixPerspectiveFovLH(.78f, (float)W / H, .5f, 200); D3D11_MAPPED_SUBRESOURCE m; ctx->Map(cam.get(), 0, D3D11_MAP_WRITE_DISCARD, 0, &m); XMStoreFloat4x4((XMFLOAT4X4*)m.pData, XMMatrixTranspose(view * proj)); ctx->Unmap(cam.get(), 0);
      UINT stride = 24, off = 0; ID3D11Buffer* vbs[] = { vb.get() }; ctx->IASetVertexBuffers(0, 1, vbs, &stride, &off); ctx->IASetInputLayout(layout.get()); ctx->IASetPrimitiveTopology(D3D11_PRIMITIVE_TOPOLOGY_TRIANGLELIST); ctx->VSSetShader(vs.get(), nullptr, 0); ctx->PSSetShader(ps.get(), nullptr, 0); ID3D11Buffer* cbs[] = { cam.get(), obj.get() }; ctx->VSSetConstantBuffers(0, 2, cbs); ctx->PSSetConstantBuffers(0, 2, cbs);
      box({ 0, -.25f, 0, 0 }, { 24, .5f, 13, 1 }, { .10f, .15f, .22f, 0 }); for (int s : { -1, 1 }) { box({ s * 12.2f, .4f, 0, 0 }, { .4f, 1.3f, 13.8f, 0 }, { .2f, .28f, .4f, 0 }); box({ 0, .4f, s * 6.7f, 0 }, { 24, 1.3f, .4f, 0 }, { .2f, .28f, .4f, 0 }); }
      box({ p[0].x, .8f, p[0].y, 0 }, { 1.1f, 1.6f, 1.1f, 0 }, { 1, .35f, .15f, .25f + flash }); box({ p[1].x, .8f, p[1].y, 0 }, { 1.1f, 1.6f, 1.1f, 0 }, { .1f, .65f, 1, .25f + flash });
      for (int i = 0; i < extra; i++) { float a = i * 2.39996f + (float)t * .15f, r = 13 + sqrtf((float)i) * .16f; float h = sinf((float)t * 2 + i * .37f) * .6f; box({ cosf(a) * r, h - 1.5f, sinf(a) * r * .8f + 3, 0 }, { .16f, .16f, .16f, 0 }, { .5f + .5f * sinf(i * .1f), .45f, .9f, .3f }); }
      ctx->ResolveSubresource(back.get(), 0, color.get(), 0, DXGI_FORMAT_B8G8R8A8_UNORM); wchar_t b[600];
      d2->BeginDraw(); swprintf_s(b, L"%d fps", fps); text(big.get(), 80, 40, b, fps >= 58 ? D2D1::ColorF(.4f, 1, .6f) : D2D1::ColorF(1, .4f, .3f));
      uint64_t used = Windows::System::MemoryManager::AppMemoryUsage() >> 20, lim = Windows::System::MemoryManager::AppMemoryUsageLimit() >> 20; swprintf_s(b, L"Boxes drawn: %d      Work per frame: %.1f ms of 16.6      Slowest frame: %.0f ms\nOpened in %.1f s      Memory %llu of %llu MB      %s", extra + 7, cpu, low, boot, used, lim, gpu.c_str()); text(small_.get(), 84, 150, b, D2D1::ColorF(.8f, .88f, 1));
      swprintf_s(b, L"Stick: move      A: SWAP PLACES (%d)      Hold RT: add boxes until it slows down      LT: remove%s", swaps, count == 0 ? L"\nTurn on a controller" : count == 1 ? L"\nOne controller found" : L""); text(small_.get(), 84, H - 170, b, D2D1::ColorF(1, 1, 1)); check_hresult(d2->EndDraw());
      work += now() - t; check_hresult(chain->Present(1, 0));
    }
  }
};
int __stdcall wWinMain(HINSTANCE, HINSTANCE, PWSTR, int) { CoreApplication::Run(make<App>()); }
