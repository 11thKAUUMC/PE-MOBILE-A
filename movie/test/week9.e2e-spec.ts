import type { INestApplication } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { Test } from '@nestjs/testing';
import { getDataSourceToken } from '@nestjs/typeorm';
import type { Server } from 'node:http';
import request from 'supertest';
import { DataSource } from 'typeorm';
import { AppModule } from '../src/app.module';
import { configureApp } from '../src/configure-app';
import { Favorite } from '../src/entity/favorite.entity';
import { Member } from '../src/entity/member.entity';
import { Rating } from '../src/entity/rating.entity';

describe('9주차 API 통합 테스트', () => {
  const database = new DataSource({
    type: 'sqljs',
    entities: [Member, Favorite, Rating],
    synchronize: true,
  });
  const credentials = { email: 'week9@example.com', password: 'MovieLog9!' };
  const movieId = 550;
  const rating = { movieId, score: 5 };
  let app: INestApplication;
  let server: Server;
  let memberId: number;
  let authorization: string;

  beforeAll(async () => {
    const module = await Test.createTestingModule({ imports: [AppModule] })
      .overrideProvider(getDataSourceToken())
      .useFactory({ factory: () => database.initialize() })
      .overrideProvider(ConfigService)
      .useValue(
        new ConfigService({
          JWT_SECRET: 'week9-e2e-secret-only-for-jest-tests',
        }),
      )
      .compile();

    app = module.createNestApplication();
    configureApp(app);
    await app.init();
    server = app.getHttpServer() as Server;

    const signup = await request(server)
      .post('/members')
      .send({ ...credentials, nickname: '영화챌린저' })
      .expect(201);
    ({ memberId } = signup.body.result as { memberId: number });
    const login = await request(server)
      .post('/auth/login')
      .send(credentials)
      .expect(200);
    const { accessToken } = login.body.result as { accessToken: string };
    authorization = `Bearer ${accessToken}`;
  });

  beforeEach(async () => {
    await database.getRepository(Favorite).clear();
    await database.getRepository(Rating).clear();
  });

  afterAll(async () => {
    await app?.close();
  });

  describe('즐겨찾기', () => {
    it('토큰 없이 등록하면 401과 AUTH401_2를 반환한다', async () => {
      const response = await request(server)
        .post('/favorites')
        .send({ movieId })
        .expect(401);
      expect(response.body).toMatchObject({
        isSuccess: false,
        code: 'AUTH401_2',
      });
    });

    it('토큰으로 등록하면 201과 저장한 영화 ID를 반환한다', async () => {
      const response = await request(server)
        .post('/favorites')
        .set('Authorization', authorization)
        .send({ movieId })
        .expect(201);
      expect(response.body).toMatchObject({
        code: 'COMMON201',
        result: { movieId },
      });
    });

    it('같은 영화에 두 번째로 등록하면 409와 FAVORITE409_1을 반환한다', async () => {
      await request(server)
        .post('/favorites')
        .set('Authorization', authorization)
        .send({ movieId })
        .expect(201);

      const response = await request(server)
        .post('/favorites')
        .set('Authorization', authorization)
        .send({ movieId })
        .expect(409);
      expect(response.body).toMatchObject({
        isSuccess: false,
        code: 'FAVORITE409_1',
      });
    });

    it('등록하지 않은 영화는 200과 isFavorite false를 반환한다', async () => {
      const response = await request(server)
        .get(`/favorites/${movieId}`)
        .set('Authorization', authorization)
        .expect(200);
      expect(response.body).toMatchObject({
        code: 'COMMON200',
        result: { isFavorite: false },
      });
    });
  });

  describe('평점', () => {
    it('토큰 없이 등록하면 401과 AUTH401_2를 반환한다', async () => {
      const response = await request(server)
        .post('/ratings')
        .send(rating)
        .expect(401);
      expect(response.body).toMatchObject({
        isSuccess: false,
        code: 'AUTH401_2',
      });
    });

    it('토큰으로 등록하면 201과 저장한 평점을 반환한다', async () => {
      const response = await request(server)
        .post('/ratings')
        .set('Authorization', authorization)
        .send(rating)
        .expect(201);
      expect(response.body).toMatchObject({
        code: 'COMMON201',
        result: rating,
      });
    });
  });

  it('영화 기록에서 즐겨찾기 중복으로 실패하면 앞서 저장한 평점도 롤백한다', async () => {
    await request(server)
      .post('/favorites')
      .set('Authorization', authorization)
      .send({ movieId })
      .expect(201);
    const ratings = database.getRepository(Rating);
    const memberFilter = { member: { memberId } };
    const ratingCount = await ratings.countBy(memberFilter);

    const response = await request(server)
      .post('/movie-records')
      .set('Authorization', authorization)
      .send({ ...rating, addToFavorites: true })
      .expect(409);

    expect(response.body).toMatchObject({ code: 'FAVORITE409_1' });
    expect(await ratings.countBy(memberFilter)).toBe(ratingCount);
    expect(await ratings.existsBy({ ...memberFilter, movieId })).toBe(false);
    expect(
      await database
        .getRepository(Favorite)
        .countBy({ ...memberFilter, movieId }),
    ).toBe(1);
  });

  it('Swagger에서 인증 없이 문서를 열고 공개 API와 인증 API를 구분한다', async () => {
    await request(server).get('/swagger-ui/').expect(200);
    await request(server).get('/docs-json').expect(200);
    const response = await request(server).get('/swagger-ui-json').expect(200);
    expect(response.body).toMatchObject({
      components: {
        securitySchemes: { bearer: { type: 'http', scheme: 'bearer' } },
      },
      paths: {
        '/favorites': { post: { security: [{ bearer: [] }] } },
        '/ratings': { post: { security: [{ bearer: [] }] } },
      },
    });
    const { paths } = response.body as {
      paths: Record<string, Record<string, { security?: unknown }>>;
    };
    expect(paths['/auth/login'].post.security).toBeUndefined();
    expect(paths['/members'].post.security).toBeUndefined();
    expect(paths['/members/{memberId}/ratings'].get.security).toBeUndefined();
  });
});
