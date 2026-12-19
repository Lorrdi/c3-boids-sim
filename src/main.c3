import std::math;
import std::io;
import std::math::random;
import rl;

const int WIDTH               = 800;
const int HEIGHT              = 450;
const float TURN_SPEED        = 4.0;
const int CENTER_X            = WIDTH / 2;
const int CENTER_Y            = HEIGHT / 2;
const float SEPARATION_RADIUS = 30.0;
const float ALIGNMENT_RADIUS  = 90.0;
const float BOUNDARY_MARGIN   = 50.0;
const float BOUNDARY_STRENGTH = 25.0;
struct Triangle
{
	Vector2 v1;
	Vector2 v2;
	Vector2 v3;
}

struct Boid
{
	Vector2 dir;
	Vector2 next_dir;
	Vector2 pos;
}

fn int main(String[] args)
{
	rl::initWindow(WIDTH, HEIGHT, "Raylib in C3!");
	rl::setTargetFPS(144);

	Vector2 boid_pos = { CENTER_X, CENTER_Y };

	DefaultRandom random;
	random::seed(&random, 12345);
	float separation_r_sqr = math::pow(SEPARATION_RADIUS, 2);
	float aligment_r_sqr   = math::pow(ALIGNMENT_RADIUS, 2);
	Boid[100] boids;
	for (int i = 0; i < 100; i++)
	{
		float random_angle = rand_in_range(0, 360);
		boids[i] = ({
			.dir = rl::vector2Rotate({ 1, 0 }, math::deg_to_rad(random_angle)),
			.pos = { rand_in_range(0, 800), rand_in_range(0, 450) }
		});
	}
	while (!rl::windowShouldClose())
	{
		float dt    = rl::getFrameTime();

		change_boids_direction(&boids, separation_r_sqr, aligment_r_sqr, dt);
		move_boids(&boids, dt);
		rl::@drawing()
		{
			rl::clearBackground(rl::BLACK);
			foreach (&boid : boids)
			{
				drawBoid(boid);
			}
			rl::drawFps(0, 20);
		};
	}

	rl::closeWindow();
	return 0;
}

fn void move_boids(Boid[] boids, float dt)
{
	foreach (&boid : boids)
	{
		boid.dir = boid.next_dir;

		float dx = (boid.dir.x * (float)40 * dt);
		float dy = (boid.dir.y * (float)40 * dt);

		boid.pos = { boid.pos.x + dx, boid.pos.y + dy };
	}
}

fn void change_boids_direction(Boid[] boids, float separation_r_sqr, float aligment_r_sqr, float dt)
{
	foreach (idx, &boid : boids)
	{
		Vector2 separation;
		Vector2 aligment;
		Vector2 boundary;
		int neighbors = 0;
		foreach (idn, boidn : boids)
		{
			if (idx == idn) continue;

			float distance_sqr = rl::vector2DistanceSqr(boid.pos, boidn.pos);

			if (distance_sqr <= separation_r_sqr)
			{
				float weight = (separation_r_sqr - distance_sqr) / separation_r_sqr;
				separation = rl::vector2Add(
					separation,
					rl::vector2Scale(rl::vector2Normalize(rl::vector2Subtract(boid.pos, boidn.pos)), weight)
				);
			}
			if (distance_sqr <= aligment_r_sqr)
			{
				aligment = rl::vector2Add(aligment, boidn.dir);
				neighbors++;
			}
		}
		apply_boundaries(boid, &boundary);
		if (neighbors)
		{
			aligment = rl::vector2Scale(aligment, 1 / (float)neighbors);
		}

		Vector2 target_dir = rl::vector2Normalize(
			rl::vector2Add(rl::vector2Add(rl::vector2Add(boid.dir, separation), aligment), boundary)
		);
		Vector2 lerp = rl::vector2Normalize(rl::vector2Lerp(boid.dir, target_dir, TURN_SPEED * dt));
		boid.next_dir = lerp;
	}
}

fn void drawBoid(Boid* boid)
{
	Vector2 base = { boid.pos.x - boid.dir.x * 20, boid.pos.y - boid.dir.y * 20 };
	Vector2 perp = rl::vector2Rotate(boid.dir, (float)math::deg_to_rad(90));
	Triangle triangle = {
		.v1 = boid.pos,
		.v2 = { base.x - perp.x * 10, base.y - perp.y * 10 },
		.v3 = { base.x + perp.x * 10, base.y + perp.y * 10 },
	};
	rl::drawTriangle(triangle.v1, triangle.v2, triangle.v3, rl::WHITE);
}

fn void apply_boundaries(Boid* boid, Vector2* boundary)
{
	bool right_boundary  = boid.pos.x >= WIDTH - BOUNDARY_MARGIN;
	bool left_boundary   = boid.pos.x <= BOUNDARY_MARGIN;
	bool top_boundary    = boid.pos.y <= BOUNDARY_MARGIN;
	bool bottom_boundary = boid.pos.y >= HEIGHT - BOUNDARY_MARGIN;
	if (left_boundary)
	{
		float weight = (BOUNDARY_MARGIN - boid.pos.x) / BOUNDARY_MARGIN * BOUNDARY_STRENGTH;
		boundary.x += weight;
	}
	if (right_boundary)
	{
		float weight = (BOUNDARY_MARGIN - (WIDTH - boid.pos.x)) / BOUNDARY_MARGIN * BOUNDARY_STRENGTH;
		boundary.x -= weight;
	}
	if (top_boundary)
	{
		float weight = (BOUNDARY_MARGIN - boid.pos.y) / BOUNDARY_MARGIN * BOUNDARY_STRENGTH;
		boundary.y += weight;
	}
	if (bottom_boundary)
	{
		float weight = (BOUNDARY_MARGIN - (HEIGHT - boid.pos.y)) / BOUNDARY_MARGIN * BOUNDARY_STRENGTH;
		boundary.y -= weight;
	}
}
