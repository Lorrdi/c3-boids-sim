import std::math;
import std::io;
import std::math::random;
import rl;

const int WIDTH    = 800;
const int HEIGHT   = 450;
const int CENTER_X = WIDTH / 2;
const int CENTER_Y = HEIGHT / 2;

const float SEPARATION_RADIUS = 30.0;
const float ALIGNMENT_RADIUS  = 60.0;
const float COHESION_RADIUS   = 90.0;
const float BOUNDARY_MARGIN   = 50.0;

const float BOUNDARY_STRENGTH   = 25.0;
const float COHESION_STRENGTH   = 5.0;
const float ALIGNMENT_STRENGTH  = 5.0;
const float SEPARATION_STRENGTH = 5.0;
const float FIELD_OF_VIEW       = 90.0;
const float TURN_SPEED          = 90.0;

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

	DefaultRandom random;
	random::seed(&random, 12345);

	float separation_r_sqr = math::pow(SEPARATION_RADIUS, 2);
	float aligment_r_sqr   = math::pow(ALIGNMENT_RADIUS, 2);
	float cohesion_r_sqr   = math::pow(COHESION_RADIUS, 2);
	float fov_threshold    = (float)math::cos(math::deg_to_rad(FIELD_OF_VIEW) / 2.0);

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
		float dt = rl::getFrameTime();

		change_boids_direction(&boids, separation_r_sqr, aligment_r_sqr, cohesion_r_sqr, dt, fov_threshold);
		move_boids(&boids, dt);

		rl::@drawing()
		{
			rl::clearBackground(rl::BLACK);
			foreach (&boid : boids)
			{
				draw_boid(boid);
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

fn Vector2 rotate_toward(Vector2 dir, Vector2 target_dir, float max_angel)
{
	float rot = rl::vector2Angle(dir, target_dir);
	return rl::vector2Rotate(dir, rl::clamp(rot, -max_angel, max_angel));
}

fn void change_boids_direction(
	Boid[] boids,
	float separation_r_sqr,
	float aligment_r_sqr,
	float cohesion_r_sqr,
	float dt,
	float fov_threshold
)
{
	foreach (idx, &boid : boids)
	{
		Vector2 separation;
		Vector2 aligment;
		Vector2 boundary;
		Vector2 group_center;
		Vector2 cohesion;

		int align_neighbors   = 0;
		int cohesion_neigbors = 0;

		foreach (idn, boidn : boids)
		{
			if (idx == idn) continue;

			float distance_sqr = rl::vector2DistanceSqr(boid.pos, boidn.pos);

			bool in_separation_radius = distance_sqr <= separation_r_sqr;

			if (in_separation_radius)
			{
				float weight = (separation_r_sqr - distance_sqr) / separation_r_sqr;
				separation = rl::vector2Add(
					separation,
					rl::vector2Scale(
						rl::vector2Normalize(rl::vector2Subtract(boid.pos, boidn.pos)),
						weight * SEPARATION_STRENGTH
					)
				);
			}
			bool in_alignment_radius = distance_sqr <= aligment_r_sqr;
			bool in_cohesion_radius  = distance_sqr <= cohesion_r_sqr;

			if (!in_alignment_radius && !in_cohesion_radius) continue;

			bool in_view_field = rl::vector2DotProduct(
				boid.dir,
				rl::vector2Normalize(rl::vector2Subtract(boidn.pos, boid.pos))
			) >= fov_threshold;

			if (!in_view_field) continue;

			if (in_alignment_radius) aligment = rl::vector2Add(aligment, boidn.dir);


			{
				align_neighbors++;
			}
			if (in_cohesion_radius)
			{
				group_center = rl::vector2Add(group_center, boidn.pos);
				cohesion_neigbors++;
			}
		}

		apply_boundaries(boid, &boundary);

		if (align_neighbors)
		{
			aligment = rl::vector2Scale(aligment, 1 / (float)align_neighbors * ALIGNMENT_STRENGTH);
		}
		if (cohesion_neigbors)
		{
			group_center = rl::vector2Scale(group_center, 1 / (float)cohesion_neigbors);
			float distance_to_center_sqr  = rl::vector2DistanceSqr(group_center, boid.pos);
			float weight                  = (distance_to_center_sqr / cohesion_r_sqr) * COHESION_STRENGTH;
			float cohesion_neigbor_weight = min((5 / (float)cohesion_neigbors), 1);
			cohesion = rl::vector2Scale(
				rl::vector2Scale(rl::vector2Normalize(rl::vector2Subtract(group_center, boid.pos)), weight),
				cohesion_neigbor_weight
			);
		}

		Vector2 target_dir = sum_vectors_normalized(boid.dir, separation, aligment, cohesion, boundary);
		boid.next_dir = rotate_toward(boid.dir, target_dir, math::deg_to_rad(TURN_SPEED) * dt);
	}
}

fn void draw_boid(Boid* boid)
{
	Vector2 base = { boid.pos.x - boid.dir.x * 20, boid.pos.y - boid.dir.y * 20 };
	Vector2 perp = rl::vector2Rotate(boid.dir, rl::PI / 2);
	Triangle triangle = {
		.v1 = boid.pos,
		.v2 = { base.x - perp.x * 10, base.y - perp.y * 10 },
		.v3 = { base.x + perp.x * 10, base.y + perp.y * 10 },
	};
	rl::drawTriangle(triangle.v1, triangle.v2, triangle.v3, rl::WHITE);
}

fn Vector2 lerp_normalized(Vector2 v1, Vector2 v2, float lerp_amount)
{
	return rl::vector2Normalize(rl::vector2Lerp(v1, v2, lerp_amount));
}

fn Vector2 sum_vectors(Vector2 ...vectors)
{
	Vector2 sum;

	foreach (Vector2 vector : vectors)
	{
		sum = rl::vector2Add(sum, vector);
	}

	return sum;
}

fn Vector2 sum_vectors_normalized(Vector2 ...vectors)
{
	Vector2 sum;

	foreach (Vector2 vector : vectors)
	{
		sum = rl::vector2Add(sum, vector);
	}

	return rl::vector2Normalize(sum);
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
