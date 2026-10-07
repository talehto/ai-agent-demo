// Browser-kirjaston JavaScript-laajennus UI-testien verkkovirhetilanteisiin
// (testing-standards.md 5.3). Browser 20.x:ssä ei ole valmista reititysavainsanaa,
// joten Playwrightin page.route otetaan käyttöön tämän laajennuksen kautta.
//
// Reititys koskee vain selaimen tekemiä /api/-pyyntöjä. Viten moduulipyyntöihin
// (esim. /src/api.ts) ei kosketa.
//
// Argumentit tulevat Robot Frameworkista merkkijonoina. Argumentin "page" täyttää
// Browser-kirjasto (aktiivinen sivu).

function isApiUrl(url) {
  return url.pathname.startsWith('/api/');
}

function methodMatches(expected, request) {
  return expected === '*' || request.method() === String(expected).toUpperCase();
}

async function mockApiResponse(method, status, body, page) {
  await page.route(isApiUrl, async (route) => {
    if (!methodMatches(method, route.request())) {
      await route.fallback();
      return;
    }
    await route.fulfill({
      status: Number(status),
      contentType: 'application/json',
      body: String(body),
    });
  });
}
mockApiResponse.rfdoc =
  'Vastaa /api/-pyyntöihin, joiden metodi on ``method`` (``*`` = kaikki), annetulla ' +
  'statuksella ja JSON-rungolla. Muut pyynnöt menevät backendille.';

async function abortApiRequests(method, page) {
  await page.route(isApiUrl, async (route) => {
    if (!methodMatches(method, route.request())) {
      await route.fallback();
      return;
    }
    await route.abort('connectionrefused');
  });
}
abortApiRequests.rfdoc =
  'Katkaisee /api/-pyynnöt (``connectionrefused``), joiden metodi on ``method`` ' +
  '(``*`` = kaikki). Simuloi tilannetta, jossa backend ei vastaa mutta verkko on päällä.';

async function clearApiRoutes(page) {
  await page.unrouteAll({ behavior: 'ignoreErrors' });
}
clearApiRoutes.rfdoc = 'Poistaa kaikki tämän laajennuksen tekemät reititykset aktiiviselta sivulta.';

module.exports = { mockApiResponse, abortApiRequests, clearApiRoutes };
