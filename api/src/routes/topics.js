// UC04–UC08 chu de, thanh vien, loi moi, tim kiem
const router = require('express').Router();
const { repo } = require('../store');
const { ok, ApiError, newId, nowISO, animalRank } = require('../util');
const { authMiddleware, checkLimit, requireTopicOwner, assertTopicWritable } = require('../auth');

async function topicView(t, uid) {
  const [members, exams, questions] = await Promise.all([
    repo.all('topicMembers'), repo.all('exams'), repo.all('questions'),
  ]);
  const view = {
    ...t,
    memberCount: members.filter((m) => m.topicId === t.id).length,
    examCount: exams.filter((e) => e.topicId === t.id).length,
    questionCount: questions.filter((q) => q.topicId === t.id).length,
  };
  // myRole phai co o MOI duong tra chu de (tao moi, xem chi tiet,
  // sua, tim kiem) — truoc day chi topics/mine gan myRole nen app
  // tai lai chi tiet chu de la mat quyen chu so huu (isOwner sai).
  if (uid) {
    view.myRole = t.ownerId === uid ? 'OWNER'
      : members.some((m) => m.topicId === t.id && m.userId === uid) ? 'MEMBER' : null;
  }
  return view;
}

router.get('/topics/public', async (req, res, next) => {
  try {
    const q = (req.query.q || '').toLowerCase();
    const page = Math.max(1, parseInt(req.query.page || '1', 10));
    const limit = Math.min(50, Math.max(1, parseInt(req.query.limit || '20', 10)));
    let list = (await repo.all('topics')).filter((t) => t.visibility === 'PUBLIC');
    if (q) list = list.filter((t) => t.name.toLowerCase().includes(q));
    const total = list.length;
    const items = [];
    for (const t of list.slice((page - 1) * limit, page * limit)) items.push(await topicView(t));
    ok(res, { items, page, limit, total });
  } catch (e) { next(e); }
});

router.use(authMiddleware);

router.get('/topics/mine', async (req, res, next) => {
  try {
    const uid = req.user.uid;
    const memberOf = new Set((await repo.all('topicMembers')).filter((m) => m.userId === uid).map((m) => m.topicId));
    const mine = (await repo.all('topics')).filter((t) => t.ownerId === uid || memberOf.has(t.id));
    const list = [];
    for (const t of mine) list.push(await topicView(t, uid));
    ok(res, list);
  } catch (e) { next(e); }
});

router.post('/topics/:id/favorite', async (req, res, next) => {
  try {
    if (!(await repo.get('topics', req.params.id))) throw new ApiError(404, 'NOT_FOUND', 'Không tìm thấy chủ đề');
    await repo.put('topicFavorites', `${req.user.uid}:${req.params.id}`, { userId: req.user.uid, topicId: req.params.id, createdAt: nowISO() });
    ok(res, null, 'Đã thêm chủ đề vào yêu thích');
  } catch (e) { next(e); }
});

router.delete('/topics/:id/favorite', async (req, res, next) => {
  try {
    await repo.del('topicFavorites', `${req.user.uid}:${req.params.id}`);
    ok(res, null, 'Đã bỏ yêu thích chủ đề');
  } catch (e) { next(e); }
});

router.get('/favorite-topics', async (req, res, next) => {
  try {
    const favs = (await repo.all('topicFavorites')).filter((f) => f.userId === req.user.uid);
    const list = [];
    for (const f of favs) {
      const t = await repo.get('topics', f.topicId);
      if (t) list.push(await topicView(t, req.user.uid));
    }
    ok(res, list);
  } catch (e) { next(e); }
});

router.post('/topics', async (req, res, next) => {
  try {
    const { name, description, visibility } = req.body || {};
    if (!name || !name.trim()) throw new ApiError(400, 'VALIDATION_ERROR', 'Thiếu tên chủ đề');
    await checkLimit(req.user.uid, { type: 'topic' });
    const topic = {
      id: newId('topic'), ownerId: req.user.uid, name: name.trim(),
      description: description || '', visibility: visibility === 'PRIVATE' ? 'PRIVATE' : 'PUBLIC',
      createdAt: nowISO(),
    };
    await repo.put('topics', topic.id, topic);
    ok(res, await topicView(topic, req.user.uid), 'Đã tạo chủ đề', 201);
  } catch (e) { next(e); }
});

router.get('/topics/:id', async (req, res, next) => {
  try {
    const topic = await repo.get('topics', req.params.id);
    if (!topic) throw new ApiError(404, 'NOT_FOUND', 'Không tìm thấy chủ đề');
    const isMember = await repo.has('topicMembers', `${topic.id}:${req.user.uid}`);
    if (topic.visibility === 'PRIVATE' && topic.ownerId !== req.user.uid && !isMember) {
      throw new ApiError(403, 'FORBIDDEN', 'Chủ đề riêng tư');
    }
    ok(res, await topicView(topic, req.user.uid));
  } catch (e) { next(e); }
});

router.patch('/topics/:id', async (req, res, next) => {
  try {
    const topic = await requireTopicOwner(req, req.params.id);
    assertTopicWritable(topic);
    const { name, description, visibility } = req.body || {};
    if (name !== undefined) topic.name = name;
    if (description !== undefined) topic.description = description;
    if (visibility !== undefined) topic.visibility = visibility === 'PRIVATE' ? 'PRIVATE' : 'PUBLIC';
    await repo.put('topics', topic.id, topic);
    ok(res, await topicView(topic, req.user.uid), 'Đã sửa chủ đề');
  } catch (e) { next(e); }
});

router.delete('/topics/:id', async (req, res, next) => {
  try {
    const topicDel = await requireTopicOwner(req, req.params.id);
    assertTopicWritable(topicDel);
    const id = req.params.id;
    await repo.del('topics', id);
    for (const [k, v] of await repo.entries('topicMembers')) if (v.topicId === id) await repo.del('topicMembers', k);
    for (const [k, v] of await repo.entries('invitations')) if (v.topicId === id) await repo.del('invitations', k);
    ok(res, null, 'Đã xóa chủ đề');
  } catch (e) { next(e); }
});

// POST topics/{id}/join — tham gia CHU DE CONG KHAI (chu de rieng tu chi di qua loi moi)
router.post('/topics/:id/join', async (req, res, next) => {
  try {
    const topic = await repo.get('topics', req.params.id);
    if (!topic) throw new ApiError(404, 'NOT_FOUND', 'Không tìm thấy chủ đề');
    if (topic.ownerId === req.user.uid) {
      ok(res, { topicId: topic.id, myRole: 'OWNER', alreadyMember: true }, 'Bạn là chủ sở hữu chủ đề này');
      return;
    }
    if (topic.visibility === 'PRIVATE') {
      throw new ApiError(403, 'FORBIDDEN', 'Chủ đề riêng tư — chỉ tham gia bằng lời mời');
    }
    const key = `${topic.id}:${req.user.uid}`;
    if (await repo.has('topicMembers', key)) {
      ok(res, { topicId: topic.id, myRole: 'MEMBER', alreadyMember: true }, 'Đã là thành viên của chủ đề');
      return;
    }
    await checkLimit(topic.ownerId, { type: 'member', topicId: topic.id, addCount: 1 });
    await repo.put('topicMembers', key, {
      topicId: topic.id, userId: req.user.uid, joinedAt: nowISO(),
    });
    ok(res, { topicId: topic.id, myRole: 'MEMBER', alreadyMember: false }, 'Đã tham gia chủ đề', 201);
  } catch (e) { next(e); }
});

router.get('/topics/:id/members', async (req, res, next) => {
  try {
    await requireTopicOwner(req, req.params.id);
    const members = (await repo.all('topicMembers')).filter((m) => m.topicId === req.params.id);
    const list = [];
    for (const m of members) {
      const u = await repo.get('users', m.userId);
      list.push({ userId: m.userId, name: u ? u.name : '', email: u ? u.email : '', joinedAt: m.joinedAt });
    }
    ok(res, list);
  } catch (e) { next(e); }
});

router.post('/topics/:id/invitations', async (req, res, next) => {
  try {
    const topic = await requireTopicOwner(req, req.params.id);
    assertTopicWritable(topic);
    const emails = (req.body && req.body.emails) || [];
    if (!Array.isArray(emails) || emails.length === 0) {
      throw new ApiError(400, 'VALIDATION_ERROR', 'Cần danh sách emails');
    }
    await checkLimit(req.user.uid, { type: 'member', topicId: topic.id, addCount: emails.length });
    const created = [];
    for (const email of emails) {
      const inv = {
        id: newId('inv'), topicId: topic.id, email: String(email).trim().toLowerCase(),
        status: 'PENDING', createdAt: nowISO(),
      };
      await repo.put('invitations', inv.id, inv);
      created.push(inv);
    }
    ok(res, created, `Đã gửi ${created.length} lời mời`, 201);
  } catch (e) { next(e); }
});

router.delete('/topics/:id/members/:userId', async (req, res, next) => {
  try {
    const topicMem = await requireTopicOwner(req, req.params.id);
    assertTopicWritable(topicMem);
    await repo.del('topicMembers', `${req.params.id}:${req.params.userId}`);
    ok(res, null, 'Đã xóa thành viên');
  } catch (e) { next(e); }
});

router.get('/invitations/mine', async (req, res, next) => {
  try {
    const email = (req.user.email || '').toLowerCase();
    const pending = (await repo.all('invitations')).filter((i) => i.email === email && i.status === 'PENDING');
    const list = [];
    for (const i of pending) {
      const t = await repo.get('topics', i.topicId);
      list.push({ ...i, topicName: t ? t.name : '' });
    }
    ok(res, list);
  } catch (e) { next(e); }
});

router.post('/invitations/:id/accept', async (req, res, next) => {
  try {
    const inv = await repo.get('invitations', req.params.id);
    if (!inv || inv.status !== 'PENDING') throw new ApiError(404, 'NOT_FOUND', 'Không tìm thấy lời mời đang chờ');
    if (inv.email !== (req.user.email || '').toLowerCase()) {
      throw new ApiError(403, 'FORBIDDEN', 'Lời mời này không dành cho tài khoản của bạn');
    }
    inv.status = 'ACCEPTED';
    await repo.put('invitations', inv.id, inv);
    await repo.put('topicMembers', `${inv.topicId}:${req.user.uid}`, {
      topicId: inv.topicId, userId: req.user.uid, joinedAt: nowISO(),
    });
    ok(res, { topicId: inv.topicId }, 'Đã tham gia chủ đề');
  } catch (e) { next(e); }
});

router.post('/invitations/:id/decline', async (req, res, next) => {
  try {
    const inv = await repo.get('invitations', req.params.id);
    if (!inv || inv.status !== 'PENDING') throw new ApiError(404, 'NOT_FOUND', 'Không tìm thấy lời mời đang chờ');
    if (inv.email !== (req.user.email || '').toLowerCase()) {
      throw new ApiError(403, 'FORBIDDEN', 'Lời mời này không dành cho tài khoản của bạn');
    }
    inv.status = 'DECLINED';
    await repo.put('invitations', inv.id, inv);
    ok(res, { topicId: inv.topicId }, 'Đã từ chối lời mời');
  } catch (e) { next(e); }
});

// Thống kê chủ đề cho chủ sở hữu (UC24, MH-27): tổng lượt làm,
// điểm trung bình (thang 10), tỉ lệ đúng, tỉ lệ đúng theo từng
// bộ đề và thành viên tích cực. Endpoint này ĐÃ có trong
// API_CONTRACT mục 2.7 từ trước nhưng chưa từng được cài đặt —
// bổ sung tối 29/11 khi nối MH-27 dữ liệu thật.
router.get('/topics/:id/stats', async (req, res, next) => {
  try {
    const topic = await requireTopicOwner(req, req.params.id);
    const exams = (await repo.all('exams')).filter((e) => e.topicId === topic.id);
    const examIds = new Set(exams.map((e) => e.id));
    const attempts = (await repo.all('attempts')).filter(
      (a) => examIds.has(a.examId) && a.submittedAt && typeof a.percent === 'number');
    const totalAttempts = attempts.length;
    const sumPercent = attempts.reduce((sum, a) => sum + a.percent, 0);
    const sumCorrect = attempts.reduce((sum, a) => sum + (a.correctCount || 0), 0);
    const sumQuestions = attempts.reduce(
      (sum, a) => sum + (a.questionIds ? a.questionIds.length : 0), 0);
    const examStats = exams.map((e) => {
      const ea = attempts.filter((a) => a.examId === e.id);
      const eq = ea.reduce((sum, a) => sum + (a.questionIds ? a.questionIds.length : 0), 0);
      const ec = ea.reduce((sum, a) => sum + (a.correctCount || 0), 0);
      return {
        examId: e.id, name: e.title, attempts: ea.length,
        correctRate: eq ? Math.round((ec / eq) * 1000) / 1000 : 0,
      };
    }).sort((x, y) => y.attempts - x.attempts);
    const byUser = new Map();
    for (const a of attempts) byUser.set(a.userId, (byUser.get(a.userId) || 0) + 1);
    const activeMembers = [];
    for (const [uid, count] of [...byUser.entries()].sort((x, y) => y[1] - x[1]).slice(0, 5)) {
      const u = await repo.get('users', uid);
      if (!u) continue;
      activeMembers.push({
        uid, name: u.name,
        animalRank: u.animalRank || animalRank(u.rankScore || 0),
        rankScore: u.rankScore || 0, attempts: count,
      });
    }
    const questions = (await repo.all('questions')).filter((q) => q.topicId === topic.id);
    const members = (await repo.all('topicMembers')).filter((m) => m.topicId === topic.id);
    ok(res, {
      topicId: topic.id, topicName: topic.name,
      totalAttempts,
      averageScore: totalAttempts ? Math.round(sumPercent / totalAttempts) / 10 : 0,
      correctRate: sumQuestions ? Math.round((sumCorrect / sumQuestions) * 1000) / 1000 : 0,
      totalQuestions: questions.length,
      totalExams: exams.length,
      totalMembers: members.length,
      examStats, activeMembers,
    });
  } catch (e) { next(e); }
});

router.get('/search', async (req, res, next) => {
  try {
    const q = (req.query.q || '').toLowerCase();
    const foundTopics = (await repo.all('topics')).filter((t) => t.visibility === 'PUBLIC' && t.name.toLowerCase().includes(q));
    const topics = [];
    for (const t of foundTopics) topics.push(await topicView(t, req.user.uid));
    const exams = (await repo.all('exams'))
      .filter((e) => e.title.toLowerCase().includes(q))
      .map((e) => ({ id: e.id, topicId: e.topicId, title: e.title }));
    ok(res, { topics, exams });
  } catch (e) { next(e); }
});

module.exports = router;
