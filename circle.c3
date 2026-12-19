import std::math;
import std::io;
import rl;
const int WIDTH  = 800;
const int HEIGHT = 450;
fn int main(String[] args)
{
	rl::initWindow(WIDTH, HEIGHT, "Raylib in C3!");
	int center_x               = WIDTH / 2;
	int center_y               = HEIGHT / 2;
	float r                    = 124;
	float a                    = 0;
	rl::RenderTexture2D canvas = rl::loadRenderTexture(WIDTH, HEIGHT);

	rl::beginTextureMode(canvas);
	rl::clearBackground(rl::BLACK);
	rl::endTextureMode();

	while (!rl::windowShouldClose())
	{
		float dt = rl::getFrameTime();

		float end_y = center_y + (r * math::sin(a));
		float end_x = center_x + (r * math::cos(a));
		rl::@drawing()
		{
			rl::beginTextureMode(canvas);
			rl::drawPixelV({ end_x, end_y }, rl::WHITE);
			rl::endTextureMode();

			rl::clearBackground(rl::BLACK);
			rl::drawTextureRec(canvas.texture, { 0, 0, 800, -450}, { 0, 0 }, rl::WHITE);
			rl::drawText(rl::textFormat("%d %d %f \0", end_x - center_x, end_y - center_y, a), 0, 20, 24, rl::WHITE);
		};
		a += dt;
	}

	rl::closeWindow();
	return 0;
}
